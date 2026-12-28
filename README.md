<img src="brand/app-icon.png" width="96" alt="Safe to Wipe icon">

# Safe to Wipe

A Mac app that shows what you would lose before you sell, return or erase your Mac.

It looks for unpushed code, files with no backup and forgotten keys, then gives you a list to work through. It never erases anything itself.

**[Download the app or try the demo](https://safe-to-wipe.vercel.app)**

> **Beta (version 0.9).** Don't rely on it as your only check before erasing a Mac.

## Install it

You need macOS 14 or later. It runs on Intel and Apple silicon Macs.

1. [Download the zip](https://safe-to-wipe.vercel.app/download/Safe-to-Wipe-0.9.zip), open it, and move Safe to Wipe to your Applications folder.
2. Open the app. macOS will say it can't be verified, because it isn't registered with Apple. Close the message without moving the app to the Trash.
3. Go to System Settings → Privacy & Security, scroll down and click **Open Anyway**. You only need to do this once.

Only do this for apps you trust. You can also [build it yourself](#build-the-app).

## What it checks

| | What it looks for |
|---|---|
| **Code** | Git projects with uncommitted changes, stashes, unpushed commits, or no remote outside this Mac |
| **Files** | Files with no backup the app can find, counted by folder |
| **Keys** | SSH and GPG keys, `.env` files, and saved logins for AWS, npm, Docker, Kubernetes, Google Cloud and GitHub |
| **Backups** | Time Machine, iCloud Drive, Dropbox and Google Drive |

Anything it can't read is listed as "Not checked", so an incomplete scan never looks like a clean one.

## How to use it

1. Open the app and press **Scan**. It checks your home folder, or another folder you choose.
2. Work through the list, biggest risks first. Save what matters, then tick it off.
3. Go through the **Backups** and **Check these yourself** pages.
4. When everything is done, erase the Mac yourself in System Settings.

macOS will ask for access to folders such as Desktop and Documents. Full Disk Access is optional: it lets the app read the date of your last Time Machine backup.

## Privacy

- Everything happens on your Mac. There is no account, tracking or upload.
- It never changes or deletes your files.
- It opens known key and login files to confirm what they are, but never shows or saves their contents. Files such as `.env` are found by name only.
- It saves only the list of places you choose to ignore.

## What it can't see

- App data in your Library folder, such as Notes, Mail and browser data
- Other user accounts, external drives and most hidden folders
- Whether your backup disk still opens, or a cloud app has finished syncing
- Backups it doesn't know about, such as USB copies or Backblaze
- Commits pushed or deleted elsewhere since a project last contacted its remote

## Build the app

You need macOS 14 or later and Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/tejas249/safe-to-wipe.git
cd safe-to-wipe/SafeToWipe
./build-app.sh
open "dist/Safe to Wipe.app"
```

This builds for the type of Mac you're using. `./build-app.sh --release` builds for Intel and Apple silicon, and makes the zip used on the website.

### Command line version

From the `SafeToWipe` folder:

```bash
swift run safetowipe-cli ~ --summary
```

Leave out `--summary` to list every finding.

### Tests

```bash
./test.sh
```

This scans a temporary, made-up home folder and compares the results with known answers.

## Run the website

You need Node.js 20.9 or later. From the main folder:

```bash
cd website
npm install
npm run dev
```

Then open http://localhost:3000. Every push to `main` deploys to https://safe-to-wipe.vercel.app.

## What's in this repo

| Folder | Contents |
|---|---|
| `SafeToWipe/` | The Mac app, its command line version and tests (Swift) |
| `website/` | The live website (Next.js) |
| `site/` | An earlier version of the website, no longer used |
| `brand/` | Logo and icon files |
