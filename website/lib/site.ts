export const name = "Safe to Wipe";
export const description =
  "Find unpushed code, files with no backup and forgotten keys before you sell, return or erase your Mac.";

/** Set this in .env.local, or in your hosting settings. See .env.example. */
export const siteUrl = process.env.NEXT_PUBLIC_SITE_URL || "http://localhost:3000";

/** The zip is made by SafeToWipe/build-app.sh --release and kept in public/download. */
export const version = "0.9";
export const downloadUrl = `/download/Safe-to-Wipe-${version}.zip`;
export const repoUrl = "https://github.com/tejas249/safe-to-wipe";
