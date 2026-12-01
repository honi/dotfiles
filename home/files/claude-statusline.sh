#!/bin/bash
# Claude Code status line
# Shows: model + effort/thinking, context window usage, session cost,
# subscription rate limits (5h and 7d) with pace and time to reset

input=$(cat)

jq -r '
  def esc: "\u001b[";
  def fg($n): "\(esc)38;5;\($n)m";
  def reset: "\(esc)0m";
  def money: (. * 100 + 0.5 | floor) as $c
    | "$\($c / 100 | floor).\($c % 100 | tostring | if length < 2 then "0" + . else . end)";
  def tokens: if . >= 1000000 then "\(. / 1000000 | round)M"
    elif . >= 1000 then "\(. / 1000 | floor)k" else tostring end;

  # Palette: green below 50%, amber below 80%, red above.
  def zone: if . < 50 then 114 elif . < 80 then 214 else 203 end;
  def bar($pct): ([($pct / 100 * 8 | round), 0] | max | [., 8] | min) as $f
    | ([range($f)] | map("▉") | join("")) + ([range(8 - $f)] | map("░") | join(""));
  def clamp8: [round, 0] | max | [., 8] | min;
  # Fill shows usage, the tick shows where usage would be at an even burn rate.
  def pacebar($pct; $frac; $color): ($pct / 100 * 8 | clamp8) as $f | ($frac * 8 | clamp8) as $t
    | [range(8) | if . < $f then "\(fg($color))▉" else "\(fg(245))░" end] as $cells
    | ($cells[:$t] | join("")) + "\(reset)│" + ($cells[$t:] | join("")) + reset;

  # Rounded so it reads at a glance: days, then hours, then 5-minute steps below 2h.
  def dur: ([., 0] | max) as $s | ($s / 3600 | round) as $h
    | if $h >= 24 then "\($s / 86400 | round)d"
      elif $s >= 7200 then "\($h)h"
      else ([($s / 300 | round) * 5, 5] | max) as $m
        | ($m / 60 | floor) as $mh | ($m % 60) as $mm
        | if $mh > 0 and $mm > 0 then "\($mh)h\($mm)m"
          elif $mh > 0 then "\($mh)h" else "\($mm)m" end
      end;

  # Colored by projected usage at reset; early in a window the projection is
  # noise, so raw usage decides instead.
  def limit($label; $len):
    if .used_percentage == null or .resets_at == null then empty
    else .used_percentage as $p
      | (.resets_at - now) as $left
      | (([$len - $left, 0] | max) / $len) as $frac
      | (if $p >= 100 then 203
         elif $frac < 0.1 then $p | zone
         else ($p / $frac) as $proj
           | if $proj < 80 then 114 elif $proj < 100 then 214 else 203 end
         end) as $c
      | "\(fg($c))\($label)\(reset) \(pacebar($p; $frac; $c)) \(fg($c))\($p | round)%\(reset) \(fg(245))\($left | dur)\(reset)"
    end;

  ((.model.id // "") | ascii_downcase) as $mid
  | (if ($mid | test("fable|mythos")) then 141
     elif ($mid | contains("sonnet")) then 75
     elif ($mid | contains("haiku")) then 114
     elif ($mid | contains("opus")) then 209
     else 180 end) as $model_color
  | ((.model.display_name // "unknown")
      | sub("\\s*\\([^)]*(1m|context)[^)]*\\)\\s*$"; ""; "i")) as $model
  | (if (.effort.level // "") != "" then " (\(.effort.level))" else "" end)
    + (if (.thinking.enabled // false) == true then " +think" else "" end) as $extras

  | (.context_window.used_percentage) as $pct
  | (.context_window.total_input_tokens) as $used
  | (.context_window.context_window_size) as $total
  | (if $pct == null then "\(fg(245))ctx n/a\(reset)"
     else "\(fg($pct | zone))ctx \(bar($pct)) \($pct | round)%\(reset)"
       + (if $used != null and $total != null
          then " \(fg(245))\($used | tokens)/\($total | tokens)\(reset)" else "" end)
     end) as $ctx_info

  | (.cost.total_cost_usd) as $main
  | (if $main == null then ""
     else "\(fg(150))\($main | money)\(reset)" end) as $cost_info

  | ([(.rate_limits.five_hour // empty | limit("5h"; 18000)),
      (.rate_limits.seven_day // empty | limit("7d"; 604800))] | join("  ")) as $limits

  | "\(fg($model_color))\($model)\(reset)\(fg(245))\($extras)\(reset)  \($ctx_info)"
    + (if $cost_info != "" then "  \($cost_info)" else "" end)
    + (if $limits != "" then "  \($limits)" else "" end)
' <<<"$input"
