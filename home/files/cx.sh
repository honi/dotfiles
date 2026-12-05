#!/usr/bin/env bash
#
# Ask Claude Code to do one thing in the current directory, and exit.
#
#   cx WORDS...         the words are the prompt, no quotes needed
#   cx                  type or paste the prompt, then Ctrl-D
#   ... | cx            the prompt comes from stdin
#   ... | cx WORDS...   the words, then stdin below them
#
# Unquoted words still go through the shell first, so quote the prompt, or run
# cx alone and type it, when it has characters the shell acts on: ' " ? * $ &
# ; | < > ( ) and backticks.
#
# Claude runs once, without a prompt to answer. Only the tools in $tools are
# approved on top of the permissions already configured; anything else that
# would ask is denied.
#
# While Claude works, its reasoning and each tool it uses are printed as they
# happen. Its closing message is held back from that and rendered with glow at
# the end, in the pager when it is longer than the screen. The exit status is 0 only when Claude finished.

set -euo pipefail

export PATH="@jq@/bin:@glow@/bin:$PATH"

# Reading and editing files, the commands that check a change (format, build,
# lint and test), and reading from git, GitHub, Jira and Confluence.
tools=(
  Read Glob Grep Edit Write
  "Bash(gofmt:*)" "Bash(go build:*)" "Bash(go vet:*)" "Bash(go test:*)" "Bash(golangci-lint:*)"
  "Bash(git status:*)" "Bash(git diff:*)" "Bash(git log:*)" "Bash(git show:*)"
  "Bash(gh pr view:*)" "Bash(gh pr list:*)" "Bash(gh pr diff:*)" "Bash(gh pr checks:*)"
  "Bash(gh issue view:*)" "Bash(gh issue list:*)" "Bash(gh run view:*)" "Bash(gh run list:*)"
  mcp__atlassian__getAccessibleAtlassianResources mcp__atlassian__atlassianUserInfo
  mcp__atlassian__getJiraIssue mcp__atlassian__listJiraIssueComments
  mcp__atlassian__searchJiraIssuesUsingJql mcp__atlassian__search
  mcp__atlassian__getConfluenceContent mcp__atlassian__searchConfluence
  mcp__atlassian__discover mcp__atlassian__executeRead
)

fail() {
  echo "cx: $*" >&2
  exit 1
}

prompt="$*"
if [[ ! -t 0 ]]; then
  input=$(cat)
  prompt="${prompt:+$prompt

}$input"
elif [[ -z $prompt ]]; then
  echo "cx: type the prompt, then Ctrl-D" >&2
  prompt=$(cat)
fi
[[ $prompt == *[![:space:]]* ]] || fail "no prompt"

stream=$(mktemp)
trap 'rm -f "$stream"' EXIT

dim="" reset=""
if [[ -t 1 ]]; then
  dim=$'\e[2m' reset=$'\e[0m'
fi

# Claude's events, one JSON object per line, as progress lines: its thinking
# and text, and one line per tool call. A text is printed when the next event
# of Claude's arrives, so the last one, which is the result, never is.
# shellcheck disable=SC2016
progress='
  def tool:
    "\($dim)→ \(.name) "
    + ((.input | .description // .file_path // .path // .pattern // .command // .prompt // "")
       | tostring | ltrimstr($dir) | split("\n")[0])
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

echo "${dim}→ Starting Claude${reset}"
claude -p --verbose --output-format stream-json --allowedTools "$(IFS=,; echo "${tools[*]}")" <<< "$prompt" \
  | tee "$stream" \
  | jq --unbuffered -nr --arg dir "$PWD/" --arg dim "$dim" --arg reset "$reset" "$progress"

result=$(jq -sr 'map(select(.type == "result")) | last // {} | if .is_error == false then .result else empty end' "$stream")
[[ -n $result ]] || fail "Claude did not finish: $(jq -sr 'map(select(.type == "result")) | last | .result // .subtype // "no result"' "$stream")"

echo
if [[ -t 1 ]]; then
  # less leaves a result that fits the screen in the terminal and exits,
  # and pages only a longer one
  PAGER=${PAGER:-less -FRX} glow -p -w0 - <<< "$result"
else
  glow -w0 - <<< "$result"
fi
