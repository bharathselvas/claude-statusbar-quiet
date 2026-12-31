#!/usr/bin/env bash
# claude-statusbar-quiet: a quieter look for claude-statusbar.
#
# claude-statusbar is by 郭立 (Guo Li, leeguooooo), MIT licence:
#   https://github.com/leeguooooo/claude-code-usage-bar
# It does all the real work. This script only restyles what "cs render" prints.
#
# No emoji, wider spacing, a few quiet colours.
# Covers all three looks of "cs theme": classic, aurora blocks and aurora thin.
# Keep "claude_statusbar" in this file's name: without it the tool adds a
# "status line taken over" warning to the bar.
#
# Colours (R;G;B). Only the tool's calm orange is swapped out, so its redder
# warning colours still show when a limit or the context gets high.
#   217;119;87  orange: limits        238;235;224 white: model, project
#   150;155;165 grey: times, tokens   125;170;230 blue: branch
#   120;190;130 green: lines added    232;116;116 red: lines removed
#
# Model line: "Model · effort · used / total". The tool cannot put the effort
# level there, so jq reads it (and the token counts, which the aurora looks do
# not print) from the data Claude Code sends, and "cs" then gets that data.
input=
[ -t 0 ] || input=$(cat)
# The tool, wherever it is installed. The long names come first because other
# programs are also called "cs".
cs=$(command -v claude-statusbar || command -v cstatus) || cs="$HOME/.local/bin/cs"
# GNU sed is "gsed" on macOS. Without GNU sed, show the normal bar.
sed=$(command -v gsed || command -v sed)
case $("$sed" --version 2>/dev/null) in
  *"(GNU sed)"*) ;;
  *) printf '%s' "$input" | "$cs" render; exit ;;
esac
{ read -r effort; read -r tokens; } < <(jq -r '
  def short: if . >= 1e6 then [1e6, "M"] elif . >= 1e3 then [1e3, "k"] else empty end as [$d, $u]
    | (. / $d * 10 | round) | "\(. / 10 | floor).\(. % 10)\($u)";
  (.effort.level? // "" | tostring | gsub("[^a-zA-Z0-9]"; "")),
  (.context_window? | objects | .current_usage as $u | .context_window_size as $size
    | if ($u | type) == "object" then $u.input_tokens + $u.cache_creation_input_tokens + $u.cache_read_input_tokens
      else $size * .used_percentage / 100 end
    | "\(short // floor)/\($size | short)")
  ' <<<"$input" 2>/dev/null)
# jq.exe on Windows ends each line with a carriage return.
effort=${effort%$'\r'} tokens=${tokens%$'\r'}
dot='\x1b[38;2;120;125;132m · ' grey='\x1b[38;2;150;155;165m'
effort="${effort:+$dot$grey$effort}"
# Aurora: swap its separate "ctx 15% · 1M" for the same tokens as classic.
aurora="${tokens:+s#   \x1b\[38;2;75;80;88m│\x1b\[0m   \x1b\[38;2;[0-9;]+mctx (\x1b\[38;2;[0-9;]+m)[0-9]+%\x1b\[0m(\x1b\[38;2;[0-9;]+m·\x1b\[38;2;[0-9;]+m[0-9.]+[kM])?#$dot\1$tokens#}"
printf '%s' "$input" | "$cs" render | LC_ALL=C "$sed" -E '
# Windows: drop the carriage return at the end of each line.
s/\r$//
# Remove the worktree note, the holiday notice and other emoji.
s/^\x1b\[2m\x1b\[[0-9;]*mworktree \([^)]*\)\x1b\[0m //
# Inside a linked worktree the tool leads with "name (🌳N)". Take that off the
# front, and keep its colour at the end of the line for the last rules.
s/^(\x1b\[38;2;[0-9;]+m)[^\x1b]+ \(🌳[0-9]+\)\x1b\[0m( |(\x1b\[[0-9;]*m)*  ·  (\x1b\[0m)?)(.*)$/\5\x03\1/
s/ \(🌳[0-9]+\)//
s/( |\x1b\[[0-9;]*m)*(\||│)( |\x1b\[[0-9;]*m)*🎁[^\x1b]*//
/^(\x1b\[[0-9;]*m)*🎁/d
s/ (⚡|✨|🎉)//g
s/⚠️//g
s/⚠//g
# Aurora limits line: its own spacing, times, separators, model and context.
s/(5h|7d)(\x1b\[0m) /\1\2  /g
s/\x1b\[38;2;75;80;88m⏰\x1b\[38;2;120;125;132m/ \x1b[38;2;150;155;165m/g
s/ +(\x1b\[38;2;75;80;88m)│(\x1b\[0m) +/   \1│\2   /g
s/(│\x1b\[0m   )\x1b\[38;2;[0-9;]+m((Opus|Sonnet|Haiku|Fable)[^\x1b]*)/\1\x1b[38;2;238;235;224m\2'"$effort"'/
'"$aurora"'
s/%(\x1b\[0m\x1b\[38;2;[0-9;]+m)·\x1b\[38;2;[0-9;]+m/% \1· \x1b[38;2;150;155;165m/
# Limits: room between label, bar and time, and inside the brackets.
s/(5h|7d)((\x1b\[[0-9;]*m)*)\[/\1\2  [ /g
s/(\x1b\[38;2;120;125;132m)\]/\1 ]/g
s/\x1b\[38;2;217;119;87m⏰/  \x1b[38;2;150;155;165m/g
s/⏰/  /g
# One flat colour for the used part of a bar: every used cell after the first
# drops its own background, so the colour of the first cell carries on.
s/\x1b\[48;2;75;80;88m/\x02/g
:flat
s/(\x1b\[48;2;[0-9;]+m(\x1b\[38;2;[0-9;]+m[^\x1b])+)\x1b\[48;2;[0-9;]+m/\1/
t flat
s/\x02/\x1b[48;2;75;80;88m/g
# Model in white, tokens in grey without brackets, wider separators.
s/\x1b\[38;2;217;119;87m([^\x1b]+)(\x1b\[0m\x1b\[38;2;120;125;132m\()/\x1b[38;2;238;235;224m\1\2/
s/\(((\x1b\[[0-9;]*m)*[0-9.]+[kM]?\/[0-9.]+[kM](\x1b\[[0-9;]*m)*)\)/'"$effort$dot"'\1/
s/\x1b\[38;2;217;119;87m([0-9.]+[kM]?\/)/\x1b[38;2;150;155;165m\1/
s/ \| /   \x1b[38;2;75;80;88m│   /g
# "4h53m" to "4h 53m" and "236k/1.0M" to "236k / 1.0M". Not on the project
# line, so a branch name is never changed.
/⤷|⎇|no git/! {
  s/([0-9]+d)([0-9]+h)/\1 \2/g
  s/([0-9]+h)([0-9]+m)/\1 \2/g
  s/([0-9.]+[kM]?)\/([0-9.]+[kM])/\1 \/ \2/
}
# Drop the dot for uncommitted changes; the ahead and behind arrows stay.
/⎇/ {
  s/ ?\x1b\[38;2;[0-9;]+m●\x1b\[0m//
  s/●(↑|↓)/\1/
}
# The session timer (show_duration) keeps its time and loses its icon.
/⎇|no git/ s/⏱(\x1b\[0m)? //
# Project line.
/⤷/ {
  s/·/ · /g
  s/⎇/ ⎇/
  s/(⎇\x1b\[0m )\x1b\[38;2;238;235;224m/\1\x1b[38;2;125;170;230m/
  s/\x1b\[38;2;217;119;87m\+/\x1b[38;2;120;190;130m+/
  s/\x1b\[38;2;229;56;59m-/\x1b[38;2;232;116;116m-/
  s/\x1b\[2m\x1b\[38;2;75;80;88m/\x1b[38;2;120;125;132m/
}
# Aurora project line (no arrow): make it match classic, in and outside git.
/⤷/! {
  # Lines added and removed, in the same colours and with a plain minus sign.
  /⎇|no git/ {
    s/\x1b\[38;2;[0-9;]+m\+([0-9])/\x1b[38;2;120;190;130m+\1/
    s/\x1b\[38;2;[0-9;]+m−([0-9])/\x1b[38;2;232;116;116m-\1/
  }
  # No git: "folder · no git" becomes "⤷ folder (no git)".
  s/^(\x1b\[[0-9;]*m)*([^\x1b]+)\x1b\[0m(\x1b\[[0-9;]*m)*  ·  (\x1b\[0m)?(\x1b\[[0-9;]*m)*no git(\x1b\[0m)?/\x1b[38;2;120;125;132m⤷ \x1b[0m\x1b[38;2;238;235;224m\2\x1b[0m \x1b[38;2;120;125;132m\x1b[3m(no git)\x1b[0m/
  # Git (branch first): put the folder first, as classic does. Each separator
  # becomes one byte so the parts can be moved around.
  /⎇/ {
    s/(\x1b\[[0-9;]*m)+  ·  (\x1b\[0m)?/\x01/g
    s/^([^\x01]*\x01)?(\x1b\[[0-9;]*m)*⎇ \x1b\[0m([^\x01]*)\x01((\x1b\]8;;[^\x07]*\x07)?)(\x1b\[[0-9;]*m)*([^\x01]*)/\1\x1b[38;2;120;125;132m⤷ \x1b[0m\4\x1b[38;2;238;235;224m\7  \x1b[38;2;75;80;88m⎇\x1b[0m \3/
    s/(⎇\x1b\[0m (\x1b\]8;;[^\x07]*\x07)?)\x1b\[38;2;[0-9;]+m/\1\x1b[38;2;125;170;230m/
    s/\x01/\x1b[38;2;75;80;88m  ·  \x1b[0m/g
  }
}
# Worktree: "⤷ folder (worktree)". The branch already says which one.
s/( (\x1b\[[0-9;]*m)* (\x1b\[[0-9;]*m)*⎇.*)\x03(.*)$/ \4(worktree)\x1b[0m\1/
s/\x03.*$//
# A fork in place of the branch symbol.
s/⎇/⑂/'
