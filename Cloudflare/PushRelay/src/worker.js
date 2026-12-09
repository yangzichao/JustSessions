import { APNsTokenSigner } from "./apns-token.js";
import { apnsHost, placeholderAlertPayload, readPushRequest } from "./push-request.js";

export const pushPath = "/v1/push";
export const maximumBodyLength = 4096;

/** @type {APNsTokenSigner | null} */
let signer = null;

/**
 * @typedef {{
 *   APNS_PRIVATE_KEY: string,
 *   APNS_KEY_ID: string,
 *   APNS_TEAM_ID: string,
 *   APNS_TOPIC: string,
 *   PUSH_RATE_LIMITER: { limit(options: { key: string }): Promise<{ success: boolean }> },
 * }} Env
 */

export default {
    /**
     * @param {Request} request
     * @param {Env} env
     */
    async fetch(request, env) {
        return relayPush(request, env, { fetchAPNs: (url, init) => fetch(url, init), nowSeconds: () => Math.floor(Date.now() / 1000) });
    },
};

/**
 * @param {Request} request
 * @param {Env} env
 * @param {{ fetchAPNs: typeof fetch, nowSeconds: () => number, tokenSigner?: APNsTokenSigner }} dependencies
 */
export async function relayPush(request, env, dependencies) {
    if (new URL(request.url).pathname !== pushPath) return new Response("Not found\n", { status: 404 });
    if (request.method !== "POST") return new Response("Method not allowed\n", { status: 405, headers: { Allow: "POST" } });

    const text = await request.text();
    if (text.length > maximumBodyLength) return new Response("Too large\n", { status: 413 });
    let body;
    try {
        body = JSON.parse(text);
    } catch {
        return new Response("Bad request\n", { status: 400 });
    }
    const push = readPushRequest(body);
    if (push === null) return new Response("Bad request\n", { status: 400 });

    const { success } = await env.PUSH_RATE_LIMITER.limit({ key: push.pushToken });
    if (!success) return new Response("Too many pushes\n", { status: 429 });

    const tokenSigner =
        dependencies.tokenSigner ??
        (signer ??= new APNsTokenSigner({ privateKeyPEM: env.APNS_PRIVATE_KEY, keyID: env.APNS_KEY_ID, teamID: env.APNS_TEAM_ID }));
    const response = await dependencies.fetchAPNs(`${apnsHost(push.environment)}/3/device/${push.pushToken}`, {
        method: "POST",
        headers: {
            authorization: `bearer ${await tokenSigner.token(dependencies.nowSeconds())}`,
            "apns-topic": env.APNS_TOPIC,
            "apns-push-type": "alert",
            "apns-priority": "10",
            "apns-expiration": String(dependencies.nowSeconds() + 3600),
            "content-type": "application/json",
        },
        body: JSON.stringify(placeholderAlertPayload(push.ciphertext)),
    });
    if (response.ok) return new Response(null, { status: 204 });
    if (response.status === 400 || response.status === 410) return new Response("Push token rejected\n", { status: 410 });
    const { reason } = await response.json().catch(() => ({}));
    return new Response(`Apple refused the push: ${response.status} ${reason ?? "without a reason"}\n`, { status: 502 });
}
