#!/usr/bin/env bash
#
# Review the uncommitted changes of a repository, then have Claude Code
# address the comments.
#
#   review    from anywhere inside a git repository
#
# tuicr opens on every uncommitted change: staged, unstaged and untracked.
# Write the comments before quitting (:wq, or :w then :q). Nothing has to be
# exported: tuicr keeps them in a review session, announces that session's
# name on stderr, and the comments are read from it once tuicr exits. Quitting
# with no comments ends the run.
#
# Claude then runs once, without a prompt to answer: it checks every comment
# against the code (reproducing a reported bug, confirming a requested action
# applies), edits the working tree, and exits. It never stages or commits.
# Only the tools in $tools are approved on top of the permissions already
# configured; anything else that would ask is denied.
#
# While Claude works, its reasoning and each tool it uses are printed as they
# happen. Its closing message is held back from that and rendered with glow at
# the end.
#
# The session is cleared when Claude succeeds, so the next review starts
# empty. When Claude fails the comments stay, and the next run picks them up.

set -euo pipefail

export PATH="@tuicr@/bin:@jq@/bin:@glow@/bin:$PATH"

# Reading and editing files, read-only git, and the commands that check a
# change: format, build, lint and test.
tools=(
  Read Glob Grep Edit Write
  "Bash(git status:*)" "Bash(git diff:*)" "Bash(git log:*)" "Bash(git show:*)"
  "Bash(gofmt:*)" "Bash(go build:*)" "Bash(go vet:*)" "Bash(go test:*)" "Bash(golangci-lint:*)"
)

fail() {
  echo "review: $*" >&2
  exit 1
}

top=$(git rev-parse --show-toplevel 2> /dev/null) || fail "not inside a git repository"
# comments carry paths relative to the top of the repository
cd "$top"

log=$(mktemp)
stream=$(mktemp)
trap 'rm -f "$log" "$stream"' EXIT

status=0
tuicr --working-tree --no-update-check 2> "$log" || status=$?
slug=$(sed -n 's/^tuicr-session: //p' "$log" | tail -n 1)
grep -v '^tuicr-session: ' "$log" >&2 || true
((status == 0)) || exit "$status"
[[ -n $slug ]] || fail "tuicr did not announce a review session"

# tuicr removes a session that ends with no comments and no reviewed files
comments=$(tuicr review comments --session "$slug" 2> /dev/null) || comments='[]'
count=$(jq length <<< "$comments")
if ((count == 0)); then
  echo "review: no comments"
  exit 0
fi

list=$(jq -r '
  to_entries[]
  | .value as $c
  | "\(.key + 1). "
    + (if $c.path then "`\($c.location)`" else "(whole review)" end)
    + (if $c.side == "old" then " (removed lines)" else "" end)
    + (if $c.comment_type != "none" then " [\($c.comment_type)]" else "" end)
    + " - \($c.content)"
' <<< "$comments")

prompt="I reviewed the uncommitted changes in this repository (staged, unstaged and
untracked) and left the comments below. Each one names the file and the lines
it is about; line numbers are those of the file as it is now, unless marked as
removed lines.

$list

Work through them like this:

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

dim="" reset=""
if [[ -t 1 ]]; then
  dim=$'\e[2m' reset=$'\e[0m'
fi

echo "review: handing $count comment(s) to Claude"
echo
echo "$list"
echo

# Claude's events, one JSON object per line, as progress lines: its thinking
# and text, and one line per tool call. A text is printed when the next event
# of Claude's arrives, so the last one, which is the result, never is.
# shellcheck disable=SC2016
progress='
  def tool:
    "\($dim)→ \(.name) "
    + ((.input | .description // .file_path // .path // .pattern // .command // .prompt // "")
       | tostring | ltrimstr($top) | split("\n")[0])
    + $reset;
  foreach inputs as $e ({};
    if $e.type == "assistant" then
      .out = (if .text then [.text, ""] else [] end)
      | .text = null
      | reduce $e.message.content[] as $b (.;
          if $b.type == "text" then .text = $b.text
          elif $b.type == "thinking" and (($b.thinking // "") != "") then
            .out += ["\($dim)\($b.thinking)\($reset)", ""]
          elif $b.type == "tool_use" then .out += [$b | tool]
          else . end)
    else .out = [] end;
    .out[])
'

claude -p --verbose --output-format stream-json --allowedTools "$(IFS=,; echo "${tools[*]}")" <<< "$prompt" \
  | tee "$stream" \
  | jq --unbuffered -nr --arg top "$top/" --arg dim "$dim" --arg reset "$reset" "$progress"

result=$(jq -sr 'map(select(.type == "result")) | last // {} | if .is_error == false then .result else empty end' "$stream")
[[ -n $result ]] || fail "Claude did not finish: $(jq -sr 'map(select(.type == "result")) | last | .result // .subtype // "no result"' "$stream")"

echo
glow - <<< "$result"

tuicr review clear --session "$slug" > /dev/null
