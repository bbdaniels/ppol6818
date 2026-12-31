#!/bin/bash
# Tests of the timed save (inst/codespace/save.sh), on a GitHub copy and two
# codespaces made in a temporary folder. Usage: bash save.sh <path to save.sh>
save=$(readlink -f "$1")
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
export PPOL6818_SAVE_ORIGIN="$t/hub" PPOL6818_SAVE_LOG="$t/log" PPOL6818_SAVE_MAX=1000 PPOL6818_SAVE_TABLE_MAX=400
export GIT_CONFIG_GLOBAL="$t/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name Test; git config --global user.email test@example.com
git config --global init.defaultBranch main; git config --global advice.detachedHead false
fails=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }
once() { PPOL6818_ROOT="$t/$1" bash "$save" once; }
hub() { git -C "$t/hub/project-pair01.git" "$@"; }

mkdir -p "$t/hub" "$t/a" "$t/b" "$t/seed"
git init -q --bare "$t/hub/project-pair01.git"
git clone -q "$t/hub/project-pair01.git" "$t/seed/p" 2>/dev/null
( cd "$t/seed/p" && printf 'data/\n' > .gitignore && printf 'one\ntwo\nthree\n' > deck.qmd && git add -A && git commit -qm "Course: start" && git push -q origin main )
git clone -q "$t/hub/project-pair01.git" "$t/a/project-pair01"
git clone -q "$t/hub/project-pair01.git" "$t/b/project-pair01"
A="$t/a/project-pair01"; B="$t/b/project-pair01"

# A change is committed and pushed; the hooks run.
printf '#!/bin/sh\ntouch "%s/hooked"\n' "$t" > "$A/.git/hooks/pre-commit"; chmod +x "$A/.git/hooks/pre-commit"
echo mine > "$A/notes.md"; once a
ok "a change reaches GitHub" '[ "$(hub show main:notes.md 2>/dev/null)" = mine ]'
ok "it is an automatic save" '[ "$(hub log -1 --format=%s main)" = "Automatic save" ]'
ok "the repository hooks ran" '[ -e "$t/hooked" ]'
n=$(hub rev-list --count main); once a
ok "nothing changed, nothing committed" '[ "$(hub rev-list --count main)" = "$n" ]'

# A commit made by hand is pushed.
echo more >> "$A/notes.md"; git -C "$A" commit -qam "By hand"; once a
ok "a commit made by hand is pushed" '[ "$(hub log -1 --format=%s main)" = "By hand" ]'

# Ignored data and a file that is too large stay out.
mkdir -p "$A/data"; echo secret > "$A/data/acs.csv"; head -c 5000 /dev/zero > "$A/big.bin"; echo x > "$A/small.md"; once a
ok "ignored data stays out" '! hub show main:data/acs.csv >/dev/null 2>&1'
ok "a file that is too large stays out" '! hub show main:big.bin >/dev/null 2>&1'
head -c 500 /dev/zero > "$A/rows.csv"; echo "id,answer" > "$A/answers.csv"; once a
ok "a large table file stays out" '! hub show main:rows.csv >/dev/null 2>&1'
ok "a small table file goes" '[ "$(hub show main:answers.csv 2>/dev/null)" = "id,answer" ]'
rm "$A/rows.csv"
ok "the rest of that save goes" '[ "$(hub show main:small.md 2>/dev/null)" = x ]'
rm "$A/big.bin"

# The partner, behind, is brought up to date.
once b
ok "the partner gets the work" '[ "$(cat "$B/small.md" 2>/dev/null)" = x ]'

# Both change different files.
echo fromA > "$A/a.md"; echo fromB > "$B/b.md"; once a; once b; once a
ok "different files: both on GitHub" '[ "$(hub show main:a.md)" = fromA ] && [ "$(hub show main:b.md)" = fromB ]'
ok "different files: both in each codespace" '[ -e "$A/b.md" ] && [ -e "$B/a.md" ]'

# Both typed the same text into the same file (co-type): no clash.
for d in "$A" "$B"; do printf 'one\ntwo together\nthree\n' > "$d/deck.qmd"; done
once a; once b; once a
ok "the same text in both: saved" '[ "$(hub show main:deck.qmd | sed -n 2p)" = "two together" ]'
ok "the same text in both: files untouched" '[ "$(sed -n 2p "$A/deck.qmd")" = "two together" ] && [ -z "$(git -C "$B" status --porcelain)" ]'

# Both changed the same line differently: the codespace saving last keeps its text.
sed -i '2s/.*/two by A/' "$A/deck.qmd"; sed -i '2s/.*/two by B/' "$B/deck.qmd"; echo extraA >> "$A/a.md"
once a; once b
ok "a clash: the later codespace's text is kept" '[ "$(sed -n 2p "$B/deck.qmd")" = "two by B" ] && [ "$(hub show main:deck.qmd | sed -n 2p)" = "two by B" ]'
ok "a clash: the rest of the partner's save is merged" '[ "$(tail -1 "$B/a.md")" = extraA ]'
ok "a clash: the partner's text is in the history" 'hub log -p --full-history main -- deck.qmd | grep -q "^+two by A"'
once a
ok "a clash: the first codespace follows" '[ "$(sed -n 2p "$A/deck.qmd")" = "two by B" ]'

# A file Git cannot merge by lines (a spreadsheet): the later codespace's copy is kept.
head -c 300 /dev/urandom > "$A/form.xlsx"; once a; once b
head -c 300 /dev/urandom > "$A/form.xlsx"; head -c 300 /dev/urandom > "$B/form.xlsx"; sumB=$(md5sum < "$B/form.xlsx")
once a; once b; once a
ok "a spreadsheet clash: the later copy is kept everywhere" '[ "$(hub show main:form.xlsx | md5sum)" = "$sumB" ] && [ "$(md5sum < "$A/form.xlsx")" = "$sumB" ]'

# Left alone: another branch, a merge under way, an origin that is not the course's.
git -C "$A" checkout -q -b side; echo s > "$A/side.md"; once a
ok "another branch is left alone" '[ -n "$(git -C "$A" status --porcelain)" ] && ! hub show main:side.md >/dev/null 2>&1'
rm "$A/side.md"; git -C "$A" checkout -q main; git -C "$A" branch -q -D side
touch "$A/.git/MERGE_HEAD"; echo m > "$A/mid.md"; once a
ok "a merge under way is left alone" '[ -n "$(git -C "$A" status --porcelain)" ]'
rm "$A/.git/MERGE_HEAD"; once a
ok "and saved once it is over" '[ "$(hub show main:mid.md 2>/dev/null)" = m ]'

# A clash the pull left marked in a file is not saved until it is resolved.
once b; echo fromhub >> "$B/deck.qmd"; once b
echo unsaved >> "$A/deck.qmd"; git -C "$A" pull -q --rebase --autostash >/dev/null 2>&1
ok "the pull left a marked clash" 'grep -q "^<<<<<<<" "$A/deck.qmd" && [ -n "$(git -C "$A" ls-files -u)" ]'
n=$(hub rev-list --count main); once a
ok "a marked clash is not saved" '[ "$(hub rev-list --count main)" = "$n" ] && ! hub show main:deck.qmd | grep -q "^<<<<<<<"'
git -C "$A" checkout -q --theirs deck.qmd; git -C "$A" add deck.qmd; git -C "$A" stash drop -q; once a
ok "and saved once it is resolved" 'hub show main:deck.qmd | grep -q "^unsaved" && ! hub show main:deck.qmd | grep -q "^<<<<<<<"'

git init -q "$t/a/other"; git -C "$t/a/other" remote add origin https://example.com/x.git; echo o > "$t/a/other/o.md"; once a
ok "a repository that is not the course's is left alone" '! git -C "$t/a/other" rev-parse -q --verify HEAD >/dev/null 2>&1'

# GitHub out of reach: the commit is kept and goes later.
mv "$t/hub/project-pair01.git" "$t/hub/away.git"; echo off > "$A/offline.md"; once a
ok "out of reach: committed here" '[ -z "$(git -C "$A" status --porcelain)" ]'
mv "$t/hub/away.git" "$t/hub/project-pair01.git"; once a
ok "back in reach: pushed" '[ "$(hub show main:offline.md 2>/dev/null)" = off ]'

echo; [ "$fails" -eq 0 ] && echo "All passed." || { echo "$fails failed."; cat "$t/log" 2>/dev/null; }
exit "$fails"
