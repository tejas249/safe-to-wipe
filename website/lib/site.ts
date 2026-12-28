export const name = "Safe to Wipe";
export const description =
  "Find unpushed code, files with no backup and forgotten keys before you sell, return or erase your Mac.";

/** Set these in .env.local, or in your hosting settings. See .env.example. */
export const siteUrl = process.env.NEXT_PUBLIC_SITE_URL || "http://localhost:3000";
export const betaUrl = process.env.NEXT_PUBLIC_BETA_URL || "";
