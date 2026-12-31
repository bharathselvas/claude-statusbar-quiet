#!/usr/bin/env bash
# A real install in a throwaway HOME: gets claude-statusbar from the network,
# draws the bar the way Claude Code does, then undoes it. Changes nothing of
# yours. Needs jq, git, perl, and uv or pipx. Runs on Linux, macOS and Windows
# (Git Bash).
here=$(cd "$(dirname "$0")" && pwd); repo=$(cd "$here/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
pass=0; fail=0
ok(){ if eval "$2"; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL $1"; fi; }
j(){ jq "$@" | tr -d '\r'; } # jq.exe ends lines with CR LF
emoji(){ perl -CS -0777 -ne 'exit(!/[\x{1F300}-\x{1FAFF}\x{23E9}-\x{23FA}\x{2600}-\x{27BF}]/)'; }
text(){ perl -pe 's/\x1b\]8;;[^\x07]*\x07//g; s/\x1b\[[0-9;]*m//g'; }
CR=$'\r'

win=; case $(uname -s) in MINGW* | MSYS* | CYGWIN*) win=1 ;; esac
export HOME="$work/home" CLAUDE_STATUSBAR_NO_UPDATE=1 COLUMNS=200
export PIPX_HOME="$HOME/pipx" PIPX_BIN_DIR="$HOME/.local/bin"
export UV_TOOL_DIR="$HOME/uv-tools" UV_TOOL_BIN_DIR="$HOME/.local/bin"
unset CLAUDE_CONFIG_DIR XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
# Windows programs look here for the home folder, not at HOME.
[ -z "$win" ] || export USERPROFILE="$(cygpath -w "$HOME")"

# Leave out folders that already hold the tool, so the installer installs one.
clean=
IFS=: read -ra dirs <<<"$PATH"
for d in "${dirs[@]}"; do
  [ -e "$d/claude-statusbar" ] || [ -e "$d/cstatus" ] || clean=$clean${clean:+:}$d
done
PATH=$clean

# Your old status line, with a path in it that Git Bash could rewrite.
mkdir -p "$HOME/.claude"
S=$HOME/.claude/settings.json
echo '{"model":"opus","statusLine":{"type":"command","command":"node ~/.claude/mine.js --dir=/tmp/x","padding":0}}' >"$S"
before=$(j -cS . "$S")

ok 'installs' 'bash "$repo/install.sh" >"$work/log" 2>&1'
cat "$work/log"
line=$(j -r .statusLine.command "$S")
ok "status line set (got $line)" '[ "$line" = "bash ~/.claude/claude_statusbar_quiet.sh" ]'
tool=$HOME/.local/bin/claude-statusbar
ok 'tool installed here' '[ -x "$tool" ]'

git init -q -b main "$work/demo-app"
git -C "$work/demo-app" -c user.name=demo -c user.email=demo@example.com commit -q --allow-empty -m one
dir=$work/demo-app; [ -z "$win" ] || dir=$(cygpath -w "$dir")
now=$(date +%s)
j --arg dir "$dir" --argjson now "$now" '
  .cwd = $dir | .workspace = {current_dir: $dir, project_dir: $dir}
  | .rate_limits.five_hour.resets_at = $now + 15270
  | .rate_limits.seven_day.resets_at = $now + 374400
' "$here/samples/payload.json" >"$work/payload.json"

# Claude Code runs the command through bash and sends the data on stdin. The
# first run only fills the tool's cache.
draw(){ bash -c "$line" <"$work/payload.json" >/dev/null 2>&1; sleep 2; bash -c "$line" <"$work/payload.json"; }
for look in classic aurora-block aurora-thin; do
  case $look in
    classic) "$tool" config set style classic >/dev/null ;;
    *) "$tool" config set style aurora >/dev/null; "$tool" config set bar_glyph "${look#aurora-}" >/dev/null ;;
  esac
  out=$(draw); plain=$(text <<<"$out")
  printf '\n%s:\n%s\n' "$look" "$out"
  ok "$look: two lines"             '[ "$(grep -c "" <<<"$out")" = 2 ]'
  ok "$look: no carriage returns"   '! grep -qF "$CR" <<<"$out"'
  ok "$look: no emoji"              '! emoji <<<"$out"'
  ok "$look: limits"                '[[ "$plain" == "5h  "*"14%"*"7d  "*"16%"* ]]'
  ok "$look: model, effort, tokens" '[[ "$plain" == *"Sonnet 5.6 · high · 128.4k / 1.0M"* ]]'
  ok "$look: folder and branch"     '[[ "$plain" == *"⤷ demo-app  ⑂ main"* ]]'
done

# Running the installer again (an update) keeps the look you chose.
C=$HOME/.claude/claude-statusbar.json
ok 'installs again' 'bash "$repo/install.sh" >"$work/log" 2>&1'
ok 'look kept'      '[ "$(j -r .bar_glyph "$C")" = thin ] && [ "$(j -r .style "$C")" = null ]'

ok 'undoes' 'bash "$repo/install.sh" --uninstall >"$work/log" 2>&1'
cat "$work/log"
ok "settings.json as before (got $(j -cS . "$S"))" '[ "$(j -cS . "$S")" = "$before" ]'

echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
