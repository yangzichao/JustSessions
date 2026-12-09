import assert from "node:assert/strict";
import { test } from "node:test";

import { APNsTokenSigner, tokenLifetimeSeconds } from "../src/apns-token.js";
import { readPushRequest } from "../src/push-request.js";
import worker, { relayPush } from "../src/worker.js";

const pushToken = "a".repeat(64);
const ciphertext = Buffer.from("sealed notification").toString("base64");

async function makeSigner() {
    const keys = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
    const der = Buffer.from(await crypto.subtle.exportKey("pkcs8", keys.privateKey)).toString("base64");
    const privateKeyPEM = `-----BEGIN PRIVATE KEY-----\n${der.match(/.{1,64}/g).join("\n")}\n-----END PRIVATE KEY-----\n`;
    return { signer: new APNsTokenSigner({ privateKeyPEM, keyID: "KEY123", teamID: "TEAM456" }), publicKey: keys.publicKey, privateKeyPEM };
}

function makeEnv({ allows = true } = {}) {
    const limitedKeys = [];
    return {
        env: {
            APNS_PRIVATE_KEY: "unused",
            APNS_KEY_ID: "KEY123",
            APNS_TEAM_ID: "TEAM456",
            APNS_TOPIC: "dev.zichaoyang.justsessions.phone",
            PUSH_RATE_LIMITER: {
                async limit({ key }) {
                    limitedKeys.push(key);
                    return { success: allows };
                },
            },
        },
        limitedKeys,
    };
}

function pushRequest(body, { method = "POST", path = "/v1/push" } = {}) {
    return new Request(`https://relay.example${path}`, {
        method,
        body: method === "POST" ? (typeof body === "string" ? body : JSON.stringify(body)) : undefined,
    });
}

async function relay(request, { env = makeEnv().env, status = 200, appleBody = null } = {}) {
    const { signer } = await makeSigner();
    const sent = [];
    const response = await relayPush(request, env, {
        tokenSigner: signer,
        nowSeconds: () => 1_800_000_000,
        fetchAPNs: async (url, init) => {
            sent.push({ url, init });
            return new Response(appleBody, { status });
        },
    });
    return { response, sent };
}

test("forwards the ciphertext to Apple behind a placeholder alert", async () => {
    const { response, sent } = await relay(pushRequest({ pushToken, environment: "production", ciphertext }));
    assert.equal(response.status, 204);
    assert.equal(sent.length, 1);
    assert.equal(sent[0].url, `https://api.push.apple.com/3/device/${pushToken}`);
    assert.equal(sent[0].init.headers["apns-topic"], "dev.zichaoyang.justsessions.phone");
    assert.equal(sent[0].init.headers["apns-push-type"], "alert");
    assert.match(sent[0].init.headers.authorization, /^bearer [\w-]+\.[\w-]+\.[\w-]+$/);
    const payload = JSON.parse(sent[0].init.body);
    assert.deepEqual(payload, {
        aps: { alert: { title: "JustSessions", body: "A session needs you" }, sound: "default", "mutable-content": 1 },
        sealedContent: ciphertext,
    });
});

test("sends sandbox pushes to Apple's sandbox", async () => {
    const { sent } = await relay(pushRequest({ pushToken, environment: "sandbox", ciphertext }));
    assert.equal(sent[0].url, `https://api.sandbox.push.apple.com/3/device/${pushToken}`);
});

test("refuses malformed requests without calling Apple", async () => {
    const bodies = [
        "not json",
        {},
        { pushToken: "xyz", environment: "production", ciphertext },
        { pushToken, environment: "staging", ciphertext },
        { pushToken, environment: "production", ciphertext: "not base64!" },
        { pushToken, environment: "production", ciphertext: "A".repeat(2052) },
    ];
    for (const body of bodies) {
        const { response, sent } = await relay(pushRequest(body));
        assert.equal(response.status, 400, JSON.stringify(body));
        assert.equal(sent.length, 0);
    }
    assert.equal((await relay(pushRequest("x".repeat(5000)))).response.status, 413);
    assert.equal((await relay(pushRequest(null, { method: "GET" }))).response.status, 405);
    assert.equal((await relay(pushRequest({}, { path: "/other" }))).response.status, 404);
});

test("limits each push token and stops at the limit", async () => {
    const limited = makeEnv({ allows: false });
    const { response, sent } = await relay(pushRequest({ pushToken: "A".repeat(64), environment: "production", ciphertext }), {
        env: limited.env,
    });
    assert.equal(response.status, 429);
    assert.equal(sent.length, 0);
    assert.deepEqual(limited.limitedKeys, [pushToken]);
});

test("tells the Mac when Apple rejects the push token", async () => {
    const body = { pushToken, environment: "production", ciphertext };
    assert.equal((await relay(pushRequest(body), { status: 410 })).response.status, 410);
    assert.equal((await relay(pushRequest(body), { status: 500 })).response.status, 502);
});

test("signs a provider token Apple can verify and reuses it for 50 minutes", async () => {
    const { signer, publicKey } = await makeSigner();
    const token = await signer.token(1_800_000_000);
    const [header, claims, signature] = token.split(".");
    assert.deepEqual(JSON.parse(Buffer.from(header, "base64url")), { alg: "ES256", kid: "KEY123" });
    assert.deepEqual(JSON.parse(Buffer.from(claims, "base64url")), { iss: "TEAM456", iat: 1_800_000_000 });
    const verified = await crypto.subtle.verify(
        { name: "ECDSA", hash: "SHA-256" },
        publicKey,
        Buffer.from(signature, "base64url"),
        new TextEncoder().encode(`${header}.${claims}`),
    );
    assert.equal(verified, true);
    assert.equal(await signer.token(1_800_000_000 + tokenLifetimeSeconds - 1), token);
    assert.notEqual(await signer.token(1_800_000_000 + tokenLifetimeSeconds), token);
});

test("lowercases push tokens so one phone has one rate limit", () => {
    assert.equal(readPushRequest({ pushToken: "AB".repeat(32), environment: "production", ciphertext }).pushToken, "ab".repeat(32));
});

test("calls the runtime's fetch without a receiver, which Workers requires", async () => {
    const { privateKeyPEM } = await makeSigner();
    const { env } = makeEnv();
    env.APNS_PRIVATE_KEY = privateKeyPEM;
    const runtimeFetch = globalThis.fetch;
    let sentTo = null;
    globalThis.fetch = function (url) {
        if (this !== undefined && this !== globalThis) throw new TypeError("Illegal invocation");
        sentTo = url;
        return Promise.resolve(new Response(null, { status: 200 }));
    };
    try {
        const response = await worker.fetch(pushRequest({ pushToken, environment: "production", ciphertext }), env);
        assert.equal(response.status, 204);
        assert.equal(sentTo, `https://api.push.apple.com/3/device/${pushToken}`);
    } finally {
        globalThis.fetch = runtimeFetch;
    }
});

test("tells the Mac why Apple refused a push", async () => {
    const appleBody = JSON.stringify({ reason: "InvalidProviderToken" });
    const { response } = await relay(pushRequest({ pushToken, environment: "production", ciphertext }), { status: 403, appleBody });
    assert.equal(response.status, 502);
    assert.equal(await response.text(), "Apple refused the push: 403 InvalidProviderToken\n");
});
