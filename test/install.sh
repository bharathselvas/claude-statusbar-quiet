#!/usr/bin/env bash
# Runs install.sh in a throwaway HOME, with stand-ins for claude-statusbar, uv,
# pipx and curl. Changes nothing of yours and uses no network.
# Needs jq and perl. Runs on Linux and macOS.
here=$(cd "$(dirname "$0")" && pwd); repo=$(cd "$here/.." && pwd); installer="$repo/install.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
pass=0; fail=0; n=
ok(){ if eval "$2"; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL $n: $1"; fi; }

# Only these real programs are visible to the installer, so nothing of yours
# can be picked up by accident.
mkdir "$work/sys" "$work/nojq"
for p in bash sh env cat cp mv rm rmdir mkdir mktemp dirname readlink ln chmod grep sed jq tr uname; do
  ln -s "$(command -v $p)" "$work/sys/$p"
  [ $p = jq ] || ln -s "$(command -v $p)" "$work/nojq/$p"
done

put(){ cat > "$1"; chmod +x "$1"; }
# claude-statusbar: logs its calls and edits its own config file.
put "$work/tool" <<'EOF'
#!/bin/sh
echo "$*" >> "$LOG"
case $1 in
  --help) echo "Claude Status Bar Monitor"; exit;;
  --version) echo "cs ${STUB_VERSION:-3.57.1}"; exit;;
  config) ;;
  *) exit 0;;
esac
f="$HOME/.claude/claude-statusbar.json"
mkdir -p "$HOME/.claude"; [ -f "$f" ] || echo '{}' > "$f"
case $2 in
  set) jq --arg k "$3" --arg v "$4" '.[$k]=$v' "$f" > "$f.new";;
  unset) jq --arg k "$3" 'del(.[$k])' "$f" > "$f.new";;
esac && mv "$f.new" "$f"
EOF
# uv and pipx: "installing" puts the stand-in above in ~/.local/bin.
put "$work/pkg" <<'EOF'
#!/bin/sh
echo "${0##*/} $*" >> "$LOG"
[ -z "$INSTALL_FAILS" ] || exit 1
case "$*" in *install*) mkdir -p "$HOME/.local/bin"; cp "$TOOL" "$HOME/.local/bin/claude-statusbar";; esac
EOF
put "$work/curl" <<'EOF'
#!/bin/sh
echo "curl $*" >> "$LOG"
[ -z "$CURL_FAILS" ] || exit 22
while [ $# -gt 0 ]; do [ "$1" = -o ] && out=$2; shift; done
cat "$STUB_REPO/claude_statusbar_quiet.sh" > "$out"
EOF

H="$work/home"; S="$H/.claude/settings.json"; C="$H/.claude/claude-statusbar.json"
D="$H/.claude/claude_statusbar_quiet.sh"; B="$H/.claude/claude-statusbar-quiet-backup"
OURS='{"type":"command","command":"bash ~/.claude/claude_statusbar_quiet.sh","refreshInterval":1}'

fresh(){ n=$1; rm -rf "$H" "$work/bin"; mkdir -p "$H" "$work/bin"; : > "$work/log"; extra=; path="$work/bin:$work/sys"
  cp "$work/tool" "$work/bin/claude-statusbar"; cp "$work/curl" "$work/bin/curl"; }
give(){ mkdir -p "$(dirname "$1")"; printf '%s\n' "$2" > "$1"; }
run(){ env -i HOME="$H" PATH="$path" LOG="$work/log" STUB_REPO="$repo" TOOL="$work/tool" $extra bash "$@" > "$work/out" 2>&1; }
inst(){ run "$installer" "$@"; }
piped(){ run -s -- "$@" < "$installer"; }        # as in "curl ... | bash"
same(){ [ "$(jq -cS . <<<"$1" 2>&1)" = "$(jq -cS . <<<"$2" 2>&1)" ]; }
sl(){ jq -c .statusLine "$S" 2>&1; }
logged(){ grep -qxF -- "$1" "$work/log"; }
calls(){ grep '^config ' "$work/log"; }
nothing_changed(){ [ ! -e "$D" ] && [ ! -e "$B" ] && [ -z "$(calls)" ]; }

WANT='config unset warning_threshold
config set style classic
config set critical_threshold 90
config set warning_threshold 70
config set color_ok #d97757
config set color_warn #df5849
config set color_hot #e5383b
config set narrow_layout drop
config set looks_seen 1
config set show_version false
config set show_forecast false
config set show_projection false
config set show_cache_age false
config set show_language false
config set show_todos false
config set show_per_model false
config set auto_upgrade false'

fresh 'fresh install'
ok 'succeeds'                 'inst'
ok 'script copied'            'cmp -s "$D" "$repo/claude_statusbar_quiet.sh"'
ok 'status line set'          'same "$(sl)" "$OURS"'
ok 'settings, in order'       '[ "$(calls)" = "$WANT" ]'
ok 'clone needs no download'  '! grep -q ^curl "$work/log"'
ok 'says how to undo'         'grep -qF "releases/latest/download/install.sh | bash -s -- --uninstall" "$work/out"'

fresh 'uninstall with no earlier status line'
inst
ok 'succeeds'                 'inst --uninstall'
ok 'status line key removed'  '[ "$(jq "has(\"statusLine\")" "$S")" = false ]'
ok 'script removed'           '[ ! -e "$D" ]'
ok 'background process stopped' 'logged "daemon stop"'
ok 'settings back to default' 'same "$(cat "$C")" "{}"'

fresh 'keeps your settings'
give "$S" '{"model":"opus","permissions":{"allow":["Bash(ls)"]},"statusLine":{"type":"command","command":"my-bar","padding":0}}'
give "$C" '{"style":"aurora","lang":"en"}'
before=$(cat "$S")
ok 'succeeds'                 'inst'
ok 'other keys untouched'     'same "$(jq "del(.statusLine)" "$S")" "$(jq "del(.statusLine)" <<<"$before")"'
ok 'second run succeeds'      'inst'
ok 'backup is still the first one' 'same "$(cat "$B/statusline.json")" "$(jq .statusLine <<<"$before")"'
ok 'config backup too'        'same "$(cat "$B/claude-statusbar.json")" "{\"style\":\"aurora\",\"lang\":\"en\"}"'
jq '.lang="zh"' "$C" > "$C.t" && mv "$C.t" "$C"      # you change something later
: > "$work/log"
ok 'uninstall succeeds'       'inst --uninstall'
ok 'old status line back'     'same "$(sl)" "$(jq .statusLine <<<"$before")"'
ok 'old settings back, later change kept' 'same "$(cat "$C")" "{\"style\":\"aurora\",\"lang\":\"zh\"}"'
ok 'old bar keeps running'    '! logged "daemon stop"'
ok 'backup set aside'         '[ ! -e "$B" ] && [ -f "$B.old/statusline.json" ]'
give "$S" '{"statusLine":{"type":"command","command":"other-bar"}}'
ok 'reinstall succeeds'       'inst'
ok 'and takes a new backup'   '[ "$(jq -r .command "$B/statusline.json")" = other-bar ]'

fresh 'uninstall when never installed'
give "$S" '{"statusLine":{"type":"command","command":"my-bar"}}'; give "$C" '{"style":"aurora"}'
cp "$S" "$work/s"; cp "$C" "$work/c"
ok 'succeeds'                 'inst --uninstall'
ok 'files untouched'          'cmp -s "$S" "$work/s" && cmp -s "$C" "$work/c" && [ -z "$(calls)" ]'

fresh 'you changed the status line afterwards'
inst; give "$S" '{"statusLine":{"type":"command","command":"new-bar"}}'
ok 'succeeds'                 'inst --uninstall'
ok 'yours is left alone'      '[ "$(jq -r .statusLine.command "$S")" = new-bar ]'

fresh 'running it again keeps your look'
inst
# Choosing aurora, the default look, removes "style" from the file altogether.
jq 'del(.style) | .warning_threshold="60"' "$C" > "$C.t" && mv "$C.t" "$C"; : > "$work/log"
ok 'succeeds'                 'inst'
ok 'look not forced back'     '! grep -q "^config set style" "$work/log"'
ok 'warning level stays'      '[ "$(jq -r .warning_threshold "$C")" = 60 ]'
ok 'the rest applied again'   'logged "config set show_version false"'

fresh 'running it again after "cs config reset"'
inst; echo '{}' > "$C"; : > "$work/log"
ok 'succeeds'                 'inst'
ok 'the whole look is back'   '[ "$(calls)" = "$WANT" ]'

fresh 'set up by hand before'
give "$S" "{\"statusLine\":$OURS}"
inst
ok 'uninstall succeeds'       'inst --uninstall'
ok 'not pointed at a deleted script' '[ "$(sl)" = null ]'

for bad in '{"a":1,}' '[1]' '{} {}'; do
  fresh "bad settings.json: $bad"; give "$S" "$bad"
  ok 'stops'                  '! inst'
  ok 'file unchanged'         '[ "$(cat "$S")" = "$bad" ] && nothing_changed'
done

fresh 'no jq'; path="$work/bin:$work/nojq"; put "$work/bin/dnf" </dev/null
ok 'stops'                    '! inst'
ok 'gives the command'        'grep -q "sudo dnf install jq" "$work/out"'
ok 'nothing changed'          'nothing_changed && [ ! -e "$S" ]'

fresh 'symlinked settings.json'
give "$work/dotfiles/settings.json" '{"model":"opus"}'; chmod 600 "$work/dotfiles/settings.json"
mkdir -p "$H/.claude"; ln -s "$work/dotfiles/settings.json" "$S"
ok 'succeeds'                 'inst'
ok 'still a symlink'          '[ -L "$S" ]'
ok 'target updated'           'same "$(jq -c .statusLine "$work/dotfiles/settings.json")" "$OURS"'
ok 'permissions kept'         '[ "$(ls -ln "$work/dotfiles/settings.json" | cut -c1-10)" = -rw------- ]'
inst --uninstall
ok 'symlink survives undo'    '[ -L "$S" ] && same "$(cat "$S")" "{\"model\":\"opus\"}"'

fresh 'tool missing, uv there'; rm "$work/bin/claude-statusbar"; cp "$work/pkg" "$work/bin/uv"
ok 'succeeds'                 'inst'
ok 'pinned version'           'logged "uv tool install claude-statusbar==3.57.1"'
ok 'then configured'          '[ "$(calls)" = "$WANT" ]'

fresh 'tool missing, pipx only'; rm "$work/bin/claude-statusbar"; cp "$work/pkg" "$work/bin/pipx"
ok 'succeeds'                 'inst'
ok 'pinned version'           'logged "pipx install claude-statusbar==3.57.1"'

fresh 'tool missing, no way to install'; rm "$work/bin/claude-statusbar"
ok 'stops'                    '! inst'
ok 'nothing changed'          'nothing_changed && [ ! -e "$S" ]'

fresh 'install of the tool fails'; rm "$work/bin/claude-statusbar"; cp "$work/pkg" "$work/bin/uv"; extra=INSTALL_FAILS=1
ok 'stops'                    '! inst'
ok 'nothing changed'          'nothing_changed && [ ! -e "$S" ]'

fresh 'another program is called cs'; rm "$work/bin/claude-statusbar"; cp "$work/pkg" "$work/bin/uv"
printf '#!/bin/sh\necho "cs $*" >> "$LOG"\necho "Coursier"\n' | put "$work/bin/cs"
ok 'succeeds'                 'inst'
ok 'installs the real one'    'logged "uv tool install claude-statusbar==3.57.1"'
ok 'never configures the other' '! grep -q "^cs config" "$work/log"'

fresh 'only ~/.local/bin/cs (binary install)'; rm "$work/bin/claude-statusbar"
mkdir -p "$H/.local/bin"; cp "$work/tool" "$H/.local/bin/cs"
ok 'succeeds'                 'inst'
ok 'used as it is'            '[ "$(calls)" = "$WANT" ]'

fresh 'another version'; extra=STUB_VERSION=3.60.0
ok 'succeeds'                 'inst'
ok 'says which was tested'    'grep -q 3.60.0 "$work/out" && grep -q 3.57.1 "$work/out"'

fresh 'curl | bash'
ok 'succeeds'                 'piped'
ok 'downloads the script'     'cmp -s "$D" "$repo/claude_statusbar_quiet.sh" && grep -q "raw.githubusercontent.com/bharathselvas/claude-statusbar-quiet/v1.0.0/claude_statusbar_quiet.sh" "$work/log"'
ok 'undo works piped'         'piped --uninstall && [ ! -e "$D" ]'

fresh 'download fails'; extra=CURL_FAILS=1
ok 'stops'                    '! piped'
ok 'nothing changed'          'nothing_changed && [ ! -e "$S" ]'

fresh 'CLAUDE_CONFIG_DIR'; extra=CLAUDE_CONFIG_DIR=$H/alt
ok 'succeeds'                 'inst'
ok 'uses that folder'         '[ "$(jq -r .statusLine.command "$H/alt/settings.json")" = "bash $H/alt/claude_statusbar_quiet.sh" ] && [ -f "$H/alt/claude_statusbar_quiet.sh" ] && [ ! -e "$S" ]'

# Git Bash on Windows, faked by what "uname" says there.
windows(){ printf '#!/bin/sh\necho MINGW64_NT-10.0-26100\n' | put "$work/bin/uname"; }
CR=$'\r'

fresh 'Windows: jq.exe ends lines with CR LF'; windows
put "$work/bin/jq" <<EOF
#!/usr/bin/env bash
set -o pipefail
"$(command -v jq)" "\$@" | "$(command -v perl)" -pe 's/\\n/\\r\\n/'
EOF
ok 'succeeds'                 'inst'
ok 'settings.json has no CR'  '! grep -qF "$CR" "$S"'
ok 'undo succeeds'            'inst --uninstall'
ok 'status line key removed'  '[ "$(sl)" = null ]'
ok 'background process stopped' 'logged "daemon stop"'

fresh 'Windows: no jq'; windows; path="$work/bin:$work/nojq"
ok 'stops'                    '! inst'
ok 'gives the command'        'grep -q "winget install jqlang.jq" "$work/out"'

fresh 'Windows: no uv or pipx'; windows; rm "$work/bin/claude-statusbar"; cp "$work/pkg" "$work/bin/python3"
ok 'stops'                    '! inst'
ok 'Python is not used'       '! grep -q ^python3 "$work/log"'
ok 'says how to get uv'       'grep -q "winget install astral-sh.uv" "$work/out"'
ok 'nothing changed'          'nothing_changed && [ ! -e "$S" ]'

fresh 'Windows: CLAUDE_CONFIG_DIR with backslashes'; windows; extra="CLAUDE_CONFIG_DIR=$H\\alt"
ok 'succeeds'                 'inst'
ok 'forward slashes'          '[ "$(jq -r .statusLine.command "$H/alt/settings.json")" = "bash $H/alt/claude_statusbar_quiet.sh" ]'

fresh 'unknown option'
ok 'stops'                    '! inst --bogus'
ok 'nothing changed'          'nothing_changed'

echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
