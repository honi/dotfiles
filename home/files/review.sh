#!/usr/bin/env bash
#
# Review changes of a repository, then have Claude Code address the comments.
#
#   review    from anywhere inside a git repository
#
# tuicr opens on its selection screen: pick the unstaged changes, the staged
# ones, a commit, or a range of commits (space on the first and the last),
# then confirm with enter. Write the comments before quitting (:wq, or :w then
# :q). Nothing has to be exported: tuicr keeps them in a review session, one
# per selection, and the comments are read from every session saved during
# the run once tuicr exits. Quitting with no comments ends the run.
#
# The comments of all those sessions then go to Claude through cx, which runs
# it once with a short list of approved tools and shows its progress. Claude checks
# every comment against the code (reproducing a reported bug, confirming a
# requested action applies) and edits the working tree, also when the
# comments are about commits. It never stages or commits.
#
# The sessions are cleared when Claude succeeds, so the next review of the
# same selection starts empty. When Claude fails the comments stay: open the
# selection again and save it (:w) to hand them over once more.

set -euo pipefail

export PATH="@tuicr@/bin:@jq@/bin:$PATH"

fail() {
  echo "review: $*" >&2
  exit 1
}

top=$(git rev-parse --show-toplevel 2> /dev/null) || fail "not inside a git repository"
# comments carry paths relative to the top of the repository
cd "$top"

log=$(mktemp)
# sessions saved during the run are the ones newer than this file
mark=$(mktemp)
trap 'rm -f "$log" "$mark"' EXIT

status=0
tuicr --no-update-check 2> "$log" || status=$?
# the session tuicr announces is the one it starts on, not the one selected
grep -v '^tuicr-session: ' "$log" >&2 || true
((status == 0)) || exit "$status"

# What a session covers and what its line numbers refer to: the paragraph
# that goes above its comments.
scope() {
  local source commits now old
  source=$(jq -r '.diff_source' "$1")
  commits=$(jq -r '.commit_range // [] | .[]' "$1")
  [[ -z $commits ]] || commits=$(xargs git log --no-walk --format='  %h %s' <<< "$commits")
  now="Line numbers are those of the file as it is now, unless marked as removed lines."
  old="Line numbers are those of the file as of the newest of these commits, unless
marked as removed lines. The file may have changed since: find the code a
comment is about by what it says, and make the change in the working tree."
  case "$source" in
    working_tree) echo "The uncommitted changes (staged, unstaged and untracked). $now" ;;
    staged) echo "The staged changes. $now" ;;
    unstaged) echo "The unstaged changes, untracked files included. $now" ;;
    staged_and_unstaged) echo "The staged and unstaged changes. $now" ;;
    commit_range) printf 'These commits:\n\n%s\n\n%s\n' "$commits" "$old" ;;
    working_tree_and_commits | staged_unstaged_and_commits)
      printf 'The uncommitted changes, together with these commits:\n\n%s\n\n%s\n' "$commits" "$old"
      ;;
    *) fail "don't know how to describe a review of '$source'" ;;
  esac
}

mapfile -t sessions < <(tuicr review list | jq -r '.[] | select(.kind == "local" and .comment_count > 0) | [.slug, .path] | @tsv')
slugs=()
sections=""
count=0
for session in "${sessions[@]}"; do
  IFS=$'\t' read -r slug file <<< "$session"
  [[ $file -nt $mark ]] || continue
  comments=$(tuicr review comments --session "$slug")
  # numbered across sessions, so Claude's closing lines can refer to them
  list=$(jq -r --argjson offset "$count" '
    to_entries[]
    | .value as $c
    | "\(.key + 1 + $offset). "
      + (if $c.path then "`\($c.location)`" else "(whole review)" end)
      + (if $c.side == "old" then " (removed lines)" else "" end)
      + (if $c.comment_type != "none" then " [\($c.comment_type)]" else "" end)
      + " - \($c.content)"
  ' <<< "$comments")
  sections+="$(scope "$file")"$'\n\n'"$list"$'\n\n'
  slugs+=("$slug")
  count=$((count + $(jq length <<< "$comments")))
done

if ((count == 0)); then
  echo "review: no comments"
  exit 0
fi

prompt="I reviewed changes in this repository and left the comments below, under
what each group of them is about. Each comment names the file and the lines it
refers to.

${sections}Work through them like this:

1. Identify what each comment asks for: a bug to fix, a change to make, or a
   question to answer. Read the code it points at and the surrounding diff.
2. Confirm each one before changing anything. For a reported bug, reproduce it
   or trace the code until you can show that it happens. For a requested
   action, check that it applies and what it touches. If a comment turns out
   to be wrong or no longer applies, don't change anything for it.
3. Make the fixes and changes for the confirmed comments, and nothing beyond
   them.

Don't stage, commit or push. Finish with one line per comment, by number: what
you confirmed and what you changed, or why you left it alone."

echo "review: handing $count comment(s) to Claude"
echo
echo "${sections%$'\n'}"

cx <<< "$prompt"

for slug in "${slugs[@]}"; do
  tuicr review clear --session "$slug" > /dev/null
done
