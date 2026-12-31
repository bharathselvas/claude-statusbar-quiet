#!/usr/bin/env bash
# Runs the script over saved output of claude-statusbar (made-up data) and
# checks the result. Does not need claude-statusbar itself.
# Needs GNU sed ("gsed" on macOS: brew install gnu-sed), jq, perl and python.
here=$(cd "$(dirname "$0")" && pwd); t="$here/samples"; script="$here/../claude_statusbar_quiet.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
pass=0; fail=0; n=
# The checks below use GNU sed. The script under test still finds its own.
gnu=$(command -v gsed || command -v sed); sed(){ "$gnu" "$@"; }
py=python3; "$py" -c '' 2>/dev/null || py=python
mkdir "$work/gnu"; printf '#!/bin/sh\nexec "%s" "$@"\n' "$gnu" > "$work/gnu/gsed"; chmod +x "$work/gnu/gsed"
emoji(){ perl -CS -0777 -ne 'exit(!/[\x{1F300}-\x{1FAFF}\x{23E9}-\x{23FA}\x{2600}-\x{27BF}]/)'; }

# A stand-in for claude-statusbar: prints a sample and keeps what it was sent.
stub(){ mkdir -p "$(dirname "$1")"; printf '#!/bin/sh\ncat > "%s"\ncat "%s"\n' "$work/seen.json" "$2" > "$1"; chmod +x "$1"; }
run_in(){ rm -f "$work/seen.json"; stub "$work/bin/claude-statusbar" "$1"; stub "$work/home/.local/bin/cs" "$1"
  HOME="$work/home" PATH="$work/bin:$PATH" bash "$script" <<<"$2"; }
run(){ run_in "$1" ""; }
text(){ sed 's/\x1b\]8;;[^\x07]*\x07//g; s/\x1b\[[0-9;]*m//g'; }
ok(){ if eval "$2"; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL $n: $1"; fi; }
white='38;2;238;235;224'; blue='38;2;125;170;230'; green='38;2;120;190;130'; red='38;2;232;116;116'

n=setup; ok 'the emoji check works' 'emoji <<<"a ⏱ b" && emoji <<<"🎁" && ! emoji <<<"5h ■ │ ⤷ ⎇ ⑂"'

# Every look, inside a git project.
for n in classic aurora-block aurora-thin; do
  out=$(run "$t/$n.raw"); l1=$(sed -n 1p <<<"$out"); l2=$(sed -n 2p <<<"$out"); a=$(text <<<"$l1"); b=$(text <<<"$l2")
  ok 'two rows'               '[ "$(grep -c "" <<<"$out")" = 2 ]'
  ok 'no emoji'               '! emoji <<<"$out"'
  ok 'two spaces after label' '[[ "$a" == "5h  "* && "$a" == *"7d  "* ]]'
  ok 'times spaced'           '! grep -qE "[0-9]d[0-9]|[0-9]h[0-9]" <<<"$a"'
  ok 'three-space separator'  '[[ "$a" == *"   │   "* ]]'
  ok 'model white'            'grep -qF "${white}mSonnet" <<<"$l1"'
  ok 'folder then branch'     '[[ "$b" == "⤷ demo-app  ⑂ main"* ]]'
  ok 'project white'          'grep -qF "${white}mdemo-app" <<<"$l2"'
  ok 'branch blue'            'grep -qF "${blue}mmain" <<<"$l2"'
  ok 'added green'            'grep -qE "${green}m\+[0-9]" <<<"$l2"'
  ok 'removed red, plain -'   'grep -qE "${red}m-[0-9]" <<<"$l2"'
done

# Optional extras, all on: session cost, session timer, ahead and behind arrows.
for n in classic-options aurora-block-options aurora-thin-options; do
  out=$(run "$t/$n.raw"); a=$(sed -n 1p <<<"$out" | text); b=$(sed -n 2p <<<"$out" | text)
  ok "cost on the limits line (got $a)"   '[[ "$a" == *"   │   \$ 1.23"* ]]'
  ok "arrows and plain timer (got $b)"    '[ "$b" = "⤷ demo-app  ⑂ main ↑2↓1  ·  +128 -37  ·  12m" ]'
  ok 'no emoji'                           '! emoji <<<"$out"'
done

# Outside git, every look draws line 2 the same way.
for n in classic-plain aurora-block-plain aurora-thin-plain; do
  l2=$(run "$t/$n.raw" | sed -n 2p); b=$(text <<<"$l2")
  ok "no-git line (got $b)" '[ "$b" = "⤷ plainfolder (no git)  ·  +128 -37" ]'
  ok 'folder white'         'grep -qF "${white}mplainfolder" <<<"$l2"'
  ok 'added green'          'grep -qE "${green}m\+[0-9]" <<<"$l2"'
  ok 'removed red'          'grep -qE "${red}m-[0-9]" <<<"$l2"'
done

# The dot for uncommitted changes is dropped; ahead and behind arrows stay.
E=$'\x1b'; flag(){ printf '%s[38;2;223;88;73m%s%s[0m' "$E" "$1" "$E"; }
# add_after_branch <sample> <text>: line 2 of the sample as the tool would print it.
add_after_branch(){ sed -E "2 s/(main${E}\[0m(${E}\]8;;\x07)?)/\1$2/" "$t/$1.raw" > "$work/flags.raw"; run "$work/flags.raw" | sed -n 2p | text; }
for n in classic aurora-block aurora-thin; do
  sp=' '; [ $n = classic ] && sp=
  clean=$(run "$t/$n.raw" | sed -n 2p | text)
  b=$(add_after_branch $n "$sp$(flag ●)")
  ok "no dot (got $b)" '[ "$b" = "$clean" ]'
done
n=classic-ahead; b=$(add_after_branch classic "$(flag ●) $(flag ↑2)")
ok "arrow without dot (got $b)" '[[ "$b" == "⤷ demo-app  ⑂ main ↑2"* && "$b" != *●* ]]'
n=aurora-ahead; b=$(add_after_branch aurora-block " $(flag ●↑2)")
ok "arrow without dot (got $b)" '[[ "$b" == "⤷ demo-app  ⑂ main ↑2  ·  "* ]]'
n=aurora-behind; b=$(add_after_branch aurora-thin " $(flag ●↓1)")
ok "arrow without dot (got $b)" '[[ "$b" == "⤷ demo-app  ⑂ main ↓1  ·  "* ]]'

# Aurora project line: a linked worktree, no lines changed.
n=aurora-extra
sed -E "2 s/^/${E}[38;2;150;140;200mfix-login (🌳3)${E}[0m${E}[38;2;75;80;88m  ·  ${E}[0m/" "$t/aurora-block.raw" > "$work/wt.raw"
b=$(run "$work/wt.raw" | sed -n 2p | text); ok "worktree (got $b)" '[[ "$b" == "⤷ demo-app (worktree)  ⑂ main  ·  "* ]]'
sed -E '2 s/(no git\x1b\[0m).*/\1/' "$t/aurora-block-plain.raw" > "$work/quiet.raw"
b=$(run "$work/quiet.raw" | sed -n 2p | text); ok "no lines changed (got $b)" '[ "$b" = "⤷ plainfolder (no git)" ]'

# Inside a linked worktree the line says so after the folder. Real output. The
# main folder says nothing: the classic samples above carry "worktree (0)".
for n in classic-worktree aurora-block-worktree; do
  l2=$(run "$t/$n.raw" | sed -n 2p); b=$(text <<<"$l2")
  ok "after the folder (got $b)" '[ "$b" = "⤷ demo-app (worktree)  ⑂ fix-login  ·  +128 -37" ]'
  ok 'in a colour of its own'    'grep -qE "38;2;1(68;152;226|46;139;183)m\(worktree\)" <<<"$l2"'
  ok 'folder white'              'grep -qF "${white}mdemo-app" <<<"$l2"'
  ok 'branch blue'               'grep -qF "${blue}mfix-login" <<<"$l2"'
done

# Effort level and tokens beside the model.
J='{"effort":{"level":"xhigh"},"context_window":{"context_window_size":1000000,"used_percentage":16,"current_usage":{"input_tokens":1,"cache_creation_input_tokens":0,"cache_read_input_tokens":165053}}}'
for n in classic aurora-block aurora-thin; do
  tok=165.1k; [ $n = classic ] && tok=128.4k
  a=$(run_in "$t/$n.raw" "$J" | sed -n 1p | text)
  ok 'effort beside model'       '[[ "$a" == *"Sonnet 5.6 · xhigh · $tok / 1.0M"* && "$a" != *"ctx "* ]]'
  ok 'data reaches cs unchanged' '[ "$(cat "$work/seen.json" 2>/dev/null)" = "$J" ]'
  a=$(run_in "$t/$n.raw" "$(jq -c 'del(.effort)' <<<"$J")" | sed -n 1p | text)
  ok 'no effort, one dot'        '[[ "$a" == *"Sonnet 5.6 · $tok / 1.0M"* ]]'
done
# Windows: claude-statusbar and jq.exe end lines with an extra carriage return.
CR=$'\r'; mkdir -p "$work/win"
printf '#!/bin/sh\n"%s" "$@" | "%s" "s/$/\\r/"\n' "$(command -v jq)" "$gnu" > "$work/win/jq"; chmod +x "$work/win/jq"
for look in classic aurora-block aurora-thin; do
  n=windows-$look; sed "s/\$/$CR/" "$t/$look.raw" > "$work/crlf.raw"
  a=$(PATH="$work/win:$PATH" run_in "$work/crlf.raw" "$J")
  ok 'no carriage returns'   '! grep -qF "$CR" <<<"$a"'
  ok 'same bar as elsewhere' '[ "$a" = "$(run_in "$t/$look.raw" "$J")" ]'
done
n=aurora-no-data; a=$(run "$t/aurora-block.raw" | sed -n 1p | text); ok 'keeps ctx without data' '[[ "$a" == *"ctx 13% · 1M"* ]]'

# Classic bars: the used part is one colour (red at 95%, orange at 15%).
n=classic-flat
bars(){ "$py" -I -X utf8 -c '
import re,sys
bg=None; runs=[[]]
for m in re.finditer(r"\x1b\[([0-9;]*)m|(.)",sys.stdin.readline().rstrip("\n")):
    if m[2] is None:
        if m[1].startswith("48;2;"): bg=m[1][5:]
        elif m[1]=="0": bg=None
    elif bg: runs[-1].append(bg)
    elif runs[-1]: runs.append([])
out=[]
for r in filter(None,runs):
    used=[c for c in r if c!="75;80;88"]
    out.append("%d:%s" % (len(used), ",".join(sorted(set(used)))))
print(" ".join(out))'; }
got=$(run "$t/classic-flat.raw" | bars)
ok "used part is one colour (got $got)" '[ "$got" = "10:229;56;59 2:217;119;87" ]'

# The tool is found on PATH even when it is not in ~/.local/bin.
n=other-install
rm -rf "$work/home2"; mkdir -p "$work/home2"; stub "$work/bin/claude-statusbar" "$t/classic.raw"
a=$(HOME="$work/home2" PATH="$work/bin:$work/gnu:/usr/bin:/bin" bash "$script" </dev/null 2>/dev/null | sed -n 1p | text)
ok 'found on PATH' '[[ "$a" == "5h  "* ]]'

# Without GNU sed the normal bar comes through untouched.
fake_sed(){ mkdir -p "$1"; printf '#!/bin/sh\n[ "$1" = --version ] && { %s; }\nexit 1\n' "$2" > "$1/sed"; chmod +x "$1/sed"; cp "$1/sed" "$1/gsed"; }
fake_sed "$work/bsd" 'echo "sed: illegal option" >&2; exit 1'
fake_sed "$work/busybox" 'echo "This is not GNU sed version 4.0"; exit 0'
for n in bsd busybox; do
  stub "$work/bin/claude-statusbar" "$t/classic.raw"; rm -f "$work/seen.json"
  HOME="$work/home" PATH="$work/$n:$work/bin:$PATH" bash "$script" <<<"$J" > "$work/out" 2>/dev/null
  ok 'bar passes through'        'cmp -s "$work/out" "$t/classic.raw"'
  ok 'data reaches cs unchanged' '[ "$(cat "$work/seen.json" 2>/dev/null)" = "$J" ]'
done

# GNU sed installed as "gsed" (as on macOS) is used ahead of the other sed.
n=gsed; mkdir -p "$work/mac"; cp "$work/gnu/gsed" "$work/mac/gsed"; cp "$work/bsd/sed" "$work/mac/sed"
stub "$work/bin/claude-statusbar" "$t/classic.raw"
a=$(HOME="$work/home" PATH="$work/mac:$work/bin:$PATH" bash "$script" </dev/null 2>/dev/null | sed -n 1p | text)
ok 'gsed used' '[[ "$a" == "5h  "* ]]'

echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
