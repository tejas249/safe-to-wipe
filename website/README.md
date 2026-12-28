# Safe to Wipe website

Next.js site for the Safe to Wipe Mac app.

- `npm run dev` starts it at http://localhost:3000
- `npm run build` makes the production version
- Copy `.env.example` to `.env.local` to set the site address
- The download is `public/download/Safe-to-Wipe-<version>.zip`. To update it, run `./build-app.sh --release` in `SafeToWipe/`, copy the zip from `dist/`, and set `version` in `lib/site.ts`
- Every push to `main` deploys to https://safe-to-wipe.vercel.app
