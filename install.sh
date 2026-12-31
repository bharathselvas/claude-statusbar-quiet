#!/usr/bin/env bash
# Installs claude-statusbar-quiet, or removes it with --uninstall.
#
#   curl -fsSL https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh | bash
#   curl -fsSL https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh | bash -s -- --uninstall
#
# claude-statusbar, which does the real work, is by 郭立 (Guo Li, leeguooooo):
#   https://github.com/leeguooooo/claude-code-usage-bar
#
# It never runs sudo. It changes four things: claude-statusbar itself (installed
# only if missing), that tool's settings file, one script in ~/.claude, and the
# "statusLine" key of Claude Code's settings.json.
#
# Everything is inside functions and starts on the last line, so a download that
# stops halfway runs nothing.
set -euo pipefail

VERSION=3.57.1
# The script comes from the tag of this release, never from a branch.
REPO=https://raw.githubusercontent.com/bharathselvas/claude-statusbar-quiet/v1.0.0
INSTALLER=https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh
SCRIPT=claude_statusbar_quiet.sh
# Where this file is, or empty when it is piped into bash. It has to be read
# here: inside a function bash reports "bash" for a piped script.
SELF=${BASH_SOURCE[0]-}

# Git Bash on Windows.
windows() { case $(uname -s) in MINGW* | MSYS* | CYGWIN*) return 0 ;; esac; return 1; }

CLAUDE_DIR=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
# Claude Code needs forward slashes in the status line command.
! windows || CLAUDE_DIR=${CLAUDE_DIR//\\//}
USER_SETTINGS=$CLAUDE_DIR/settings.json
TOOL_CONFIG=$HOME/.claude/claude-statusbar.json # the tool always uses this one
BACKUP=$CLAUDE_DIR/claude-statusbar-quiet-backup
DEST=$CLAUDE_DIR/$SCRIPT
VENV=$HOME/.local/share/claude-statusbar-quiet/venv
TMP=

# The settings the look expects. critical_threshold has to come before
# warning_threshold.
SETTINGS='style classic
critical_threshold 90
warning_threshold 70
color_ok #d97757
color_warn #df5849
color_hot #e5383b
narrow_layout drop
looks_seen 1
show_version false
show_forecast false
show_projection false
show_cache_age false
show_language false
show_todos false
show_per_model false
auto_upgrade false'

say() { printf '%s\n' "$*"; }
die() { printf 'claude-statusbar-quiet: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

how_to_get_jq() {
  if windows; then echo 'winget install jqlang.jq   (then open a new Git Bash window)'
  elif have dnf; then echo 'sudo dnf install jq'
  elif have apt-get; then echo 'sudo apt-get install jq'
  elif have pacman; then echo 'sudo pacman -S jq'
  elif have zypper; then echo 'sudo zypper install jq'
  elif have brew; then echo 'brew install jq'
  else echo 'see https://jqlang.org/download'
  fi
}

# Stops before anything is changed if the basics are not there.
check() {
  have jq || die "jq is needed. Nothing was changed. Install it, then run this again: $(how_to_get_jq)"
  # jq.exe ends lines with CR LF. This is defined after the test above, which
  # would otherwise find the function instead of the program.
  if windows; then jq() { command jq "$@" | tr -d '\r'; }; fi
  if [ -f "$USER_SETTINGS" ] && grep -q '[^[:space:]]' "$USER_SETTINGS"; then
    jq -es 'length == 1 and (.[0] | type) == "object"' "$USER_SETTINGS" >/dev/null 2>&1 ||
      die "$USER_SETTINGS is not a valid JSON object. Fix it, then run this again. Nothing was changed."
  fi
}

# Claude Code's settings, with a missing or empty file counting as {}.
settings_json() {
  if [ -f "$USER_SETTINGS" ] && grep -q '[^[:space:]]' "$USER_SETTINGS"; then
    cat "$USER_SETTINGS"
  else
    echo '{}'
  fi
}

# Is the status line already this script?
is_ours() {
  settings_json | jq -e --arg script "$SCRIPT" '(.statusLine.command? // "") | contains($script)' >/dev/null
}

# write_settings <jq arguments>: changes settings.json in one step, so it is
# never half written. A symlink stays a symlink and permissions are kept.
write_settings() {
  local file=$USER_SETTINGS new
  [ ! -L "$file" ] || file=$(readlink -f "$file")
  new=$file.new.$$
  mkdir -p "$(dirname "$file")"
  [ ! -f "$file" ] || cp -p "$file" "$new"
  if ! settings_json | jq "$@" >"$new"; then
    rm -f "$new"
    die "could not update $USER_SETTINGS; it was left as it was."
  fi
  mv "$new" "$file"
}

# Prints the path of claude-statusbar. Another program is also called "cs", so
# every candidate has to say who it is.
find_tool() {
  local candidate about
  for candidate in \
    "$(command -v claude-statusbar || true)" \
    "$(command -v cstatus || true)" \
    "$HOME/.local/bin/claude-statusbar" \
    "$HOME/.local/bin/cs" \
    "$(command -v cs || true)" \
    "$(have uv && uv tool dir --bin 2>/dev/null || true)/claude-statusbar"; do
    [ -x "$candidate" ] || continue
    about=$("$candidate" --help 2>&1 || true)
    case $about in
      *'Claude Status Bar'*) printf '%s\n' "$candidate"; return 0 ;;
    esac
  done
  return 1
}

install_tool() {
  local package=claude-statusbar==$VERSION name link
  local failed="Your Claude Code settings were not changed."
  if have uv; then
    say "Installing $package with uv..."
    uv tool install "$package" || die "uv could not install $package. $failed"
  elif have pipx; then
    say "Installing $package with pipx..."
    pipx install "$package" || die "pipx could not install $package. $failed"
  elif windows; then
    # A Python environment has other folder names there, so uv or pipx only.
    die "claude-statusbar is not installed, and there is no uv or pipx to install it with. Run: winget install astral-sh.uv   Then open a new Git Bash window and run this again. Nothing was changed."
  elif have python3; then
    say "Installing $package into $VENV..."
    python3 -m venv "$VENV" && "$VENV/bin/pip" install --quiet "$package" ||
      die "Python could not install $package. On Debian or Ubuntu, first run: sudo apt install python3-venv. $failed"
    mkdir -p "$HOME/.local/bin"
    for name in cs cstatus claude-statusbar; do
      link=$HOME/.local/bin/$name
      if [ -e "$link" ] || [ -L "$link" ]; then
        say "Note: $link already exists, so it was left as it is."
      else
        ln -s "$VENV/bin/$name" "$link"
      fi
    done
  else
    die "claude-statusbar is not installed, and there is no uv, pipx or python3 to install it with. Install uv (https://docs.astral.sh/uv/), then run this again. Nothing was changed."
  fi
}

# Puts the status line script in $TMP: from a clone of this repository if the
# installer is run from one, else from GitHub.
get_script() {
  local first=
  if [ -f "$SELF" ] && [ -f "$(dirname "$SELF")/$SCRIPT" ]; then
    cp "$(dirname "$SELF")/$SCRIPT" "$TMP/$SCRIPT"
  else
    have curl || die "curl is needed to download the script. Nothing was changed."
    curl -fsSL "$REPO/$SCRIPT" -o "$TMP/$SCRIPT" ||
      die "could not download $REPO/$SCRIPT. Nothing was changed."
  fi
  read -r first <"$TMP/$SCRIPT" || true
  case $first in
    '#!'*) ;;
    *) die "the downloaded script looks wrong. Nothing was changed." ;;
  esac
}

# Saves what was there before. Only the first run does this, so running the
# installer again never replaces your originals with its own settings.
backup() {
  [ ! -f "$BACKUP/statusline.json" ] || return 0
  mkdir -p "$BACKUP"
  # A status line that is already ours was set up by hand: the originals are
  # gone, so undo goes back to the defaults.
  if ! is_ours && [ -f "$TOOL_CONFIG" ]; then
    cp "$TOOL_CONFIG" "$BACKUP/claude-statusbar.json"
  else
    echo '{}' >"$BACKUP/claude-statusbar.json"
  fi
  # Written last: this file marks the backup as complete.
  if is_ours; then echo null; else settings_json | jq '.statusLine'; fi >"$BACKUP/statusline.json"
}

# Are our settings in place from an earlier run? "cs config reset" removes them.
settings_in_place() {
  { [ -f "$BACKUP/statusline.json" ] || is_ours; } &&
    jq -e '.color_ok == "#d97757"' "$TOOL_CONFIG" >/dev/null 2>&1
}

# apply_settings <tool> <again>: when running again, the look and the warning
# levels you chose since the first run are left alone. A choice that equals the
# tool's default is not saved in its file, so these are skipped, not compared.
apply_settings() {
  local tool=$1 again=$2 key value
  # An old high warning level would make the tool refuse the new pair.
  [ "$again" = yes ] || "$tool" config unset warning_threshold >/dev/null 2>&1 || true
  while read -r key value; do
    case $again:$key in
      yes:style | yes:critical_threshold | yes:warning_threshold) continue ;;
    esac
    "$tool" config set "$key" "$value" >/dev/null </dev/null ||
      say "Note: your claude-statusbar did not accept $key, so the look may differ."
  done <<<"$SETTINGS"
}

# Puts back only the settings the installer changes (and bar_glyph, which
# "cs theme" changes), so anything else you changed since then stays.
restore_settings() {
  local saved
  [ -f "$TOOL_CONFIG" ] || return 0
  saved=$(jq -c 'objects' "$BACKUP/claude-statusbar.json" 2>/dev/null) || saved=
  [ -n "$saved" ] || saved='{}'
  if jq --argjson old "$saved" --arg settings "$SETTINGS" '
      reduce (($settings | split("\n") | map(split(" ")[0])) + ["bar_glyph"])[] as $key
        (.; if ($old | has($key)) then .[$key] = $old[$key] else del(.[$key]) end)
    ' "$TOOL_CONFIG" >"$TMP/claude-statusbar.json" 2>/dev/null; then
    cat "$TMP/claude-statusbar.json" >"$TOOL_CONFIG"
  else
    say "Note: could not restore $TOOL_CONFIG; a copy of the old one is in the backup."
  fi
}

do_install() {
  local tool version line again=no
  check
  get_script
  if ! tool=$(find_tool); then
    install_tool
    tool=$(find_tool) ||
      die "claude-statusbar was installed but cannot be found. Your Claude Code settings were not changed."
  fi
  version=$("$tool" --version 2>/dev/null || true)
  case $version in
    *"$VERSION"*) ;;
    *) say "Note: you have ${version:-an unknown version}; this look was tested with claude-statusbar $VERSION." ;;
  esac

  ! settings_in_place || again=yes # read before backup() creates its files
  backup
  apply_settings "$tool" $again
  mkdir -p "$CLAUDE_DIR"
  cp "$TMP/$SCRIPT" "$DEST"
  if [ "$CLAUDE_DIR" = "$HOME/.claude" ]; then
    line="bash ~/.claude/$SCRIPT"
  else
    line=$(printf 'bash %q' "$DEST")
  fi
  write_settings --arg command "$line" \
    '.statusLine = {type: "command", command: $command, refreshInterval: 1}'

  say
  say "Done. Your Claude Code status line is now claude-statusbar-quiet."
  say "  script   $DEST"
  say "  setting  \"statusLine\" in $USER_SETTINGS"
  say "  backup   $BACKUP/"
  say "It shows up within a few seconds. If it does not, restart Claude Code."
  say "Change the look:  ${tool##*/} theme"
  say "Undo:  curl -fsSL $INSTALLER | bash -s -- --uninstall"
  if ! have claude-statusbar && ! have cstatus && [ ! -x "$HOME/.local/bin/cs" ]; then
    say "Note: add ${tool%/*} to your PATH, or the bar stays empty."
  fi
  case $("$(command -v gsed || command -v sed)" --version 2>/dev/null) in
    *"(GNU sed)"*) ;;
    *) say "Note: without GNU sed you will see the normal bar. On macOS: brew install gnu-sed" ;;
  esac
}

uninstall() {
  local ours=no old=null tool
  check
  ! is_ours || ours=yes
  if [ -f "$BACKUP/statusline.json" ]; then
    old=$(cat "$BACKUP/statusline.json")
  elif [ $ours = no ]; then
    say "claude-statusbar-quiet is not installed. Nothing to undo."
    return 0
  fi

  if [ $ours = yes ]; then
    write_settings --argjson old "$old" \
      'if $old == null then del(.statusLine) else .statusLine = $old end'
  else
    say "Your status line was changed after installing, so it is left as it is."
  fi
  restore_settings
  # With no status line left, the tool's background process has nothing to do.
  if [ $ours = yes ] && [ "$old" = null ] && tool=$(find_tool); then
    "$tool" daemon stop >/dev/null 2>&1 || true
  fi
  rm -f "$DEST"
  if [ -d "$BACKUP" ]; then
    mkdir -p "$BACKUP.old"
    mv -f "$BACKUP"/*.json "$BACKUP.old"/
    rmdir "$BACKUP"
  fi

  say "Done. claude-statusbar-quiet is removed."
  if tool=$(find_tool); then
    say "claude-statusbar itself is still installed. To remove it too:"
    case $(readlink -f "$tool") in
      */uv/tools/*) say "  uv tool uninstall claude-statusbar" ;;
      */pipx/*) say "  pipx uninstall claude-statusbar" ;;
      */claude-statusbar-quiet/venv/*) say "  rm -r ${VENV%/venv}; rm ~/.local/bin/{cs,cstatus,claude-statusbar}" ;;
      *)
        if windows; then say "  uv tool uninstall claude-statusbar   (or: pipx uninstall claude-statusbar)"
        else say "  see https://github.com/leeguooooo/claude-code-usage-bar"; fi ;;
    esac
  fi
}

main() {
  case ${1-} in
    -h | --help) say "Usage: install.sh [--uninstall]"; return ;;
    '' | --uninstall) ;;
    *) die "unknown option: $1 (the only one is --uninstall)" ;;
  esac
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT
  if [ -z "${1-}" ]; then do_install; else uninstall; fi
}

# Nothing may read the terminal: in "curl | bash" that would eat this script.
main "$@" </dev/null
