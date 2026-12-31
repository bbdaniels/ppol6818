#!/bin/bash
# PPOL 6818 timed save (Ben, 2026-12-30: "build the timed save"): every five
# minutes while the codespace is on, whatever has changed in the student's
# lab repository and in the pair's repository is committed and pushed to
# GitHub, so the work the course reads at a deadline is the work in the
# codespace and a student never has to commit or push. Nothing a student or
# an agent commits by hand is disturbed: it is pushed at the next save.
#
# One pass over one repository:
# 1. Every change Git does not ignore is committed as "Automatic save" (the
#    repository's own hooks run, so the conversations with the agents are
#    captured as at any commit). A new file larger than 50 MB is left out and
#    named in the log: GitHub refuses a file over 100 MB, and one such file
#    would stop every later push. A new table file (.csv, .tsv, .xlsx, .xls)
#    larger than 1 MB is left out too: the tables a repository keeps (answer
#    files, exhibits, the survey form) are far smaller, and one that large is
#    rows of data, which never go to GitHub.
# 2. GitHub's copy is fetched. When it has moved (the partner's save, or the
#    course's weekly files) it is merged in: where both sides changed the
#    same lines, this codespace's text is kept, since a file the pair types
#    in together holds the same live text in both codespaces (co-type), and
#    the partner's version stays in the history. A merge Git cannot make that
#    way is undone and logged; the pull at the next codespace start tells
#    the student.
# 3. The result is pushed. A push that loses a race with the partner's is
#    made again at the next save.
#
# A repository is left alone while a merge or rebase is under way in it, while
# a clash Git marked in its files is unresolved, while another git command
# holds its index, and when it is not on its main branch.
#
# Started by ppol6818::console_attach() in a codespace; one per codespace.
# `save.sh once` makes one pass and exits (the tests). PPOL6818_ROOT,
# PPOL6818_SAVE_EVERY, PPOL6818_SAVE_ORIGIN, PPOL6818_SAVE_MAX,
# PPOL6818_SAVE_TABLE_MAX and PPOL6818_SAVE_LOG override the folder, the
# seconds between saves, the text an origin must contain, the largest new
# file and the largest new table file in bytes, and the log.
root=${PPOL6818_ROOT:-/workspaces}
every=${PPOL6818_SAVE_EVERY:-300}
origin=${PPOL6818_SAVE_ORIGIN:-github.com/ppol-6818-2027/}
max=${PPOL6818_SAVE_MAX:-50000000}
tablemax=${PPOL6818_SAVE_TABLE_MAX:-1000000}
log=${PPOL6818_SAVE_LOG:-/tmp/ppol6818-save.log}
export GIT_TERMINAL_PROMPT=0

say() { echo "$(date '+%F %T') $*" >> "$log"; }

save_repo() {
  local dir=$1 name url branch main gitdir f size limit counts ahead behind
  name=$(basename "$dir")
  g() { git -C "$dir" "$@"; }
  url=$(g remote get-url origin 2>/dev/null) || return 0
  case "$url" in *"$origin"*) ;; *) return 0 ;; esac
  gitdir=$(g rev-parse --absolute-git-dir 2>/dev/null) || return 0
  for f in index.lock MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply; do
    [ -e "$gitdir/$f" ] && return 0
  done
  branch=$(g symbolic-ref -q --short HEAD) || return 0
  main=$(g symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  main=${main#origin/}
  main=${main:-main}
  [ "$branch" = "$main" ] || return 0
  # A clash Git marked in the files and left for the student (the pull at the
  # codespace start, when the partner's work met edits not yet saved): the
  # marked files are never committed. The save waits until it is resolved.
  if [ -n "$(g ls-files -u 2>/dev/null)" ]; then
    say "$name: a clash is waiting to be resolved; nothing is saved until it is."
    return 0
  fi

  # 1. Commit what changed.
  if [ -n "$(g status --porcelain 2>/dev/null)" ]; then
    g add -A >/dev/null 2>&1 || return 0
    while IFS= read -r -d '' f; do
      size=$(stat -c %s "$dir/$f" 2>/dev/null || echo 0)
      limit=$max
      case "${f,,}" in *.csv|*.tsv|*.xlsx|*.xls) limit=$tablemax ;; esac
      if [ "$size" -gt "$limit" ]; then
        g reset -q -- "$f"
        say "$name: $f is too large to save ($size bytes) and was left out."
      fi
    done < <(g diff --cached --name-only --diff-filter=A -z)
    if ! g diff --cached --quiet; then
      g commit -q -m "Automatic save" >/dev/null 2>&1 || { say "$name: could not commit."; return 0; }
    fi
  fi

  # 2. Take in what GitHub has.
  timeout 120 git -C "$dir" fetch -q origin "$main" 2>/dev/null || { say "$name: GitHub could not be reached; the save is kept here and pushed later."; return 0; }
  counts=$(g rev-list --left-right --count "HEAD...origin/$main" 2>/dev/null) || return 0
  ahead=${counts%%[[:space:]]*}
  behind=${counts##*[[:space:]]}
  if [ "$behind" -gt 0 ]; then
    if [ "$ahead" -eq 0 ]; then
      g merge -q --ff-only "origin/$main" >/dev/null 2>&1 || return 0
    elif ! g merge -q --no-edit -X ours -m "Automatic save: merged with GitHub" "origin/$main" >/dev/null 2>&1; then
      g merge --abort >/dev/null 2>&1
      say "$name: could not merge GitHub's copy; nothing was pushed."
      return 0
    fi
  fi

  # 3. Push.
  [ "$ahead" -gt 0 ] || return 0
  timeout 120 git -C "$dir" push -q origin "HEAD:$main" >/dev/null 2>&1 || say "$name: push did not go through; it is tried again at the next save."
}

save_all() {
  local d
  for d in "$root"/*/; do
    [ -e "${d}.git" ] && save_repo "${d%/}"
  done
}

if [ "$1" = once ]; then save_all; exit 0; fi
exec 9>/tmp/ppol6818-save.lock
flock -n 9 || exit 0
while sleep "$every"; do save_all; done
