#!/bin/bash
# Scans a throwaway fake home folder and compares results with known answers.
set -euo pipefail
cd "$(dirname "$0")"
swift build --product safetowipe-cli 2>&1 | tail -1
cli="$(swift build --show-bin-path)/safetowipe-cli"
T=$(mktemp -d); trap 'chmod -R u+rwx "$T"; rm -rf "$T"' EXIT
H=$T/home; mkdir -p "$H/code" "$H/Documents" "$H/.ssh"
export GIT_CONFIG_GLOBAL=$T/gitconfig
git config --file "$GIT_CONFIG_GLOBAL" user.name test
git config --file "$GIT_CONFIG_GLOBAL" user.email test@example.com
git config --file "$GIT_CONFIG_GLOBAL" init.defaultBranch main

# Pretends that everything committed so far is on GitHub.
mkrepo() { git init -q "$H/code/$1"; cd "$H/code/$1"; echo a > a; printf '.env\nnode_modules\ndata.db\n' > .gitignore; git add .; git commit -qm one; }
pushed() { git remote add origin git@github.com:x/y.git; git update-ref refs/remotes/origin/main HEAD; }
mkdir "$H/Public"; echo x > "$H/Public/shared.txt"
mkrepo clean; pushed
mkrepo dirty; pushed; echo b > "new file"; echo c >> a
mkrepo ahead; pushed; echo b > b; git add .; git commit -qm two
mkrepo branch; pushed; git checkout -qb side; echo b > b; git add .; git commit -qm two; git checkout -q main
mkrepo detached; pushed; git checkout -q --detach; echo b > b; git add .; git commit -qm two
mkrepo stashed; pushed; echo z >> a; git stash -q
mkrepo noremote
mkrepo localremote; git remote add origin "$T/elsewhere"; git update-ref refs/remotes/origin/main HEAD
mkrepo ignored; pushed; mkdir node_modules; echo x > node_modules/x; echo x > data.db; echo S=hunter2 > .env; echo x > .env.example
mkrepo tree; pushed; echo z >> a; git stash -q; git worktree add -q "$H/code/linked" -b linked
mkrepo tool; pushed; echo r > r; git add .; GIT_AUTHOR_EMAIL=dev@tool.org GIT_COMMITTER_EMAIL=dev@tool.org git commit -qm rel; git tag v1; git checkout -q v1; git branch -qD main; echo x > data.db; git reflog expire --expire=now --all
mkrepo owntag; pushed; git checkout -q --detach; echo r > r; git add .; git commit -qm mine; git tag v1
mkrepo nextdir; pushed; echo .next-3100 >> .git/info/exclude; mkdir .next-3100; echo x > .next-3100/x
git init -q "$H/code/empty"
mkdir -p "$H/code/broken/.git"
echo hello > "$H/Documents/letter.txt"; ln -s "$T" "$H/Documents/link"
mkdir "$H/Documents/locked"; chmod 000 "$H/Documents/locked"
printf -- '-----BEGIN OPENSSH PRIVATE KEY-----\n' > "$H/.ssh/id_test"; echo pub > "$H/.ssh/id_test.pub"

before=$(cd "$H/code" && find . -type f -exec shasum {} + | sort)
out=$("$cli" "$H" --no-backups); echo "$out"; echo
fail=0
has()  { grep -qF -- "$1" <<<"$out" && echo "ok    $1" || { echo "FAIL  missing: $1"; fail=1; }; }
hasnt(){ grep -qF -- "$1" <<<"$out" && { echo "FAIL  unexpected: $1"; fail=1; } || echo "ok    no $1"; }
has "verdict: red"
hasnt "tool:"; hasnt "nextdir:"; has "owntag: 1 unpushed commit"; hasnt "clean:"; hasnt "empty:"; hasnt "linked:"; hasnt "hunter2"; hasnt ".env.example"; hasnt "id_test.pub"; hasnt "node_modules"
has "dirty: 2 uncommitted changes"
has "ahead: 1 unpushed commit"; has "branch: 1 unpushed commit"; has "detached: 1 unpushed commit"
has "stashed: 1 stash"; has "tree: 1 stash"
has "noremote: Exists only on this Mac"; has "localremote: Exists only on this Mac"
has "ignored: 1 item ignored by Git"; has "ignored: .env"
has "broken: Git could not read this project"
has "Public: 1 file with no backup found"; has "Documents: 1 file with no backup found"; has "locked: No access"; has "SSH keys: id_test"
[ "$before" = "$(cd "$H/code" && find . -type f -exec shasum {} + | sort)" ] && echo "ok    scan changed no files" || { echo "FAIL  scan changed files"; fail=1; }
mkdir "$T/nothing"; "$cli" "$T/nothing" --no-backups | grep -q "verdict: green" && echo "ok    empty home is green" || { echo "FAIL  green"; fail=1; }
mkdir -p "$T/partial/Documents"; chmod 000 "$T/partial/Documents"
"$cli" "$T/partial" --no-backups | grep -q "verdict: amber" && echo "ok    unreadable folder is never green" || { echo "FAIL  partial"; fail=1; }
[ "$(grep -m1 "\[loss\]" <<<"$out" | grep -c "remote: Exists")" = 1 ] && echo "ok    biggest loss listed first" || { echo "FAIL  order"; fail=1; }

# --- backups ---
B=$(cd "$T" && pwd -P)/b; mkdir -p "$B/Documents/skip" "$B/Documents/marked" "$B/Dropbox" "$B/code"
echo 1 > "$B/Documents/old.txt"; echo 1 > "$B/Documents/skip/x"; echo 1 > "$B/Documents/marked/x"; echo 1 > "$B/Dropbox/y"
tmutil addexclusion "$B/Documents/marked"
for r in kept changed hidden; do git init -q "$B/code/$r"; (cd "$B/code/$r"; mkdir .cfg; echo a > a; echo a > .cfg/a; git add .; git commit -qm one); done
sleep 1.1; now=$(date +%s); sleep 1.1
echo 2 > "$B/Documents/new.txt"; echo 1 > "$T/moved"; touch -t 202001010000 "$T/moved"; mv "$T/moved" "$B/Documents/moved.txt"
cp -R "$B/code/kept" "$B/Dropbox/synced"; echo b > "$B/code/changed/b"; echo b > "$B/code/hidden/.cfg/a"
printf '{"personal": {"path": "%s/Dropbox", "host": 1}}' "$B" > "$T/info.json"
out=$("$cli" "$B" --tm-date=$now --dropbox-info="$T/info.json"); echo "$out"
has "[check] kept: Exists only on this Mac"; has "[loss] changed: Exists"; has "[loss] hidden: Exists"; has "[check] synced: Exists"
has "Documents: 3 files with no backup found"   # new, moved in later, and in a folder marked as excluded
has "Documents: 2 files in Time Machine"; has "Dropbox: 1 file in Dropbox"

plist() { cat > "$T/tm.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>$1</dict></plist>
P
"$cli" "$B" --tm-plist="$T/tm.plist"; }
dates="<key>SnapshotDates</key><array><date>2020-01-01T00:00:00Z</date><date>2099-01-01T00:00:00Z</date></array>"
out=$(plist "<key>SkipPaths</key><array><string>$B/Documents/skip</string></array><key>Destinations</key><array><dict>$dates</dict></array>")
has "Documents: 2 files with no backup found"; has "[check] changed: Exists"; has "Documents: 3 files in Time Machine"
out=$(plist "<key>Destinations</key><array><dict>$dates<key>ReferenceLocalSnapshotDate</key><date>2020-01-01T00:00:00Z</date></dict></array>"); hasnt "in Time Machine"
out=$(plist "<key>Destinations</key><array><dict/></array>"); hasnt "in Time Machine"; has "[loss] kept"
out=$(plist ""); hasnt "in Time Machine"
[ $fail = 0 ] && echo "ALL PASSED"; exit $fail
