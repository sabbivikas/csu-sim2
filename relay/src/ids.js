// Account ids: "g" (guest) + 12 Crockford base32 characters. Google accounts later can use another prefix.
export const RULES_PID_RE = /^g[0-9A-HJKMNP-TV-Z]{12}$/;
