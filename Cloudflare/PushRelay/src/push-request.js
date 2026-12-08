export const maximumCiphertextLength = 2048;

const pushTokenPattern = /^[0-9a-f]{64,200}$/i;
const base64Pattern = /^[A-Za-z0-9+/]+={0,2}$/;
const environments = new Set(["sandbox", "production"]);

/**
 * Reads a push the Mac asks for, or returns null when any field is missing or malformed.
 * @param {unknown} body
 * @returns {{ pushToken: string, environment: "sandbox" | "production", ciphertext: string } | null}
 */
export function readPushRequest(body) {
    if (typeof body !== "object" || body === null) return null;
    const { pushToken, environment, ciphertext } = /** @type {Record<string, unknown>} */ (body);
    if (typeof pushToken !== "string" || !pushTokenPattern.test(pushToken)) return null;
    if (typeof environment !== "string" || !environments.has(environment)) return null;
    if (typeof ciphertext !== "string" || ciphertext.length > maximumCiphertextLength || !base64Pattern.test(ciphertext)) return null;
    return { pushToken: pushToken.toLowerCase(), environment: /** @type {"sandbox" | "production"} */ (environment), ciphertext };
}

/**
 * The alert Apple shows until the phone's notification extension replaces it with the text it decrypts from `c`.
 * @param {string} ciphertext
 */
export function apnsPayload(ciphertext) {
    return {
        aps: {
            alert: { title: "JustSessions", body: "A session needs you" },
            sound: "default",
            "mutable-content": 1,
        },
        c: ciphertext,
    };
}

/** @param {"sandbox" | "production"} environment */
export function apnsHost(environment) {
    return environment === "sandbox" ? "https://api.sandbox.push.apple.com" : "https://api.push.apple.com";
}
