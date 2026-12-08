// Apple refuses a provider token older than an hour and one renewed more often than every 20 minutes.
export const tokenLifetimeSeconds = 50 * 60;

/**
 * Signs and reuses the ES256 provider token APNs takes in place of a certificate.
 */
export class APNsTokenSigner {
    /**
     * @param {{ privateKeyPEM: string, keyID: string, teamID: string }} credentials
     */
    constructor({ privateKeyPEM, keyID, teamID }) {
        this.privateKeyPEM = privateKeyPEM;
        this.keyID = keyID;
        this.teamID = teamID;
        /** @type {{ token: string, issuedAt: number } | null} */
        this.cached = null;
        /** @type {Promise<CryptoKey> | null} */
        this.signingKey = null;
    }

    /** @param {number} nowSeconds */
    async token(nowSeconds) {
        if (this.cached && nowSeconds - this.cached.issuedAt < tokenLifetimeSeconds) return this.cached.token;
        const header = base64URL(JSON.stringify({ alg: "ES256", kid: this.keyID }));
        const claims = base64URL(JSON.stringify({ iss: this.teamID, iat: nowSeconds }));
        const signingInput = `${header}.${claims}`;
        this.signingKey ??= importPrivateKey(this.privateKeyPEM);
        const signature = await crypto.subtle.sign(
            { name: "ECDSA", hash: "SHA-256" },
            await this.signingKey,
            new TextEncoder().encode(signingInput),
        );
        const token = `${signingInput}.${base64URL(new Uint8Array(signature))}`;
        this.cached = { token, issuedAt: nowSeconds };
        return token;
    }
}

/** @param {string} pem */
function importPrivateKey(pem) {
    const body = pem.replace(/-----(BEGIN|END) PRIVATE KEY-----/g, "").replace(/\s+/g, "");
    const der = Uint8Array.from(atob(body), (character) => character.charCodeAt(0));
    return crypto.subtle.importKey("pkcs8", der, { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
}

/** @param {string | Uint8Array} value */
function base64URL(value) {
    const bytes = typeof value === "string" ? new TextEncoder().encode(value) : value;
    let binary = "";
    for (const byte of bytes) binary += String.fromCharCode(byte);
    return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
