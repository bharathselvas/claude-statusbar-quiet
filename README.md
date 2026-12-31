<a id="top"></a>
<div align="center">

# claude-statusbar-quiet

### A clean, emoji-free status line for Claude Code.

Your 5-hour and weekly usage limits, reset times, model, effort level,<br>
context tokens, git branch and git worktree, spaced out and in a few quiet colours.<br>
**One paste to install. One paste to undo.**

[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![tests](https://github.com/bharathselvas/claude-statusbar-quiet/actions/workflows/test.yml/badge.svg)](https://github.com/bharathselvas/claude-statusbar-quiet/actions/workflows/test.yml)
![Platform: Linux, macOS, Windows](https://img.shields.io/badge/platform-Linux%20%7C%20macOS%20%7C%20Windows-333)
![Shell: bash](https://img.shields.io/badge/shell-bash-4eaa25?logo=gnubash&logoColor=white)
![Tested with claude-statusbar 3.57.1](https://img.shields.io/badge/claude--statusbar-3.57.1-d97757)

<img src="docs/screenshots/hero.png" alt="Claude Code with the quiet status line under the prompt" width="900">

<sub>Real screenshots from a Claude Code session on a small demo project.</sub>

</div>

> [!NOTE]
> **Unofficial.** The limits, reset times, context numbers and speed are all the work of
> **[claude-statusbar](https://github.com/leeguooooo/claude-code-usage-bar)** by
> **郭立 (Guo Li, [leeguooooo](https://github.com/leeguooooo))**. This repo only changes how its output looks,
> and needs it installed. It is not endorsed by the author. If you find this useful, please star the original.

**Jump to:** [Three looks](#three-looks) · [Worktrees](#git-worktrees) · [Install](#install) · [Commands](#commands) ·
[Before and after](#before-and-after) · [What it shows](#what-it-shows) · [Undo](#undo) · [FAQ](#faq)

## Three looks

All three come with it. Run `cs theme` to switch. The preview inside that picker shows the tool's own look;
the bar in Claude Code shows this one.

**Classic**

<img src="docs/screenshots/classic.png" alt="Classic look, with bracketed bars" width="900">

**Aurora blocks**

<img src="docs/screenshots/aurora-blocks.png" alt="Aurora look with block bars" width="900">

**Aurora thin**

<img src="docs/screenshots/aurora-thin.png" alt="Aurora look with thin line bars" width="900">

## Git worktrees

The bar works with [git worktrees](https://git-scm.com/docs/git-worktree), extra working folders for the same
repository. In your main folder it adds nothing. In a linked worktree it says so, so you do not commit in the
wrong place.

```text
⤷ demo-app  ⑂ main                     your main folder
⤷ demo-app (worktree)  ⑂ fix-login     a linked worktree
```

## Install

Pick one of the two.

### Option 1: let Claude Code do it

Paste this into Claude Code:

```text
Install claude-statusbar-quiet for me.
1. Download the installer, read it, and tell me briefly what it will change:
   https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh
2. When I say yes, run it with bash. If something is missing, give me the exact
   command to install it. On Windows, run it in Git Bash.
3. Check that ~/.claude/settings.json is still valid JSON and its statusLine runs
   claude_statusbar_quiet.sh.
```

### Option 2: one command

Paste this into a terminal and press Enter:

```bash
curl -fsSL https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh | bash
```

The bar appears in Claude Code within a few seconds. If it does not, restart Claude Code.

**You need** `bash`, `curl` and [`jq`](https://jqlang.org). If claude-statusbar is not installed yet, the
installer gets it with `uv`, `pipx` or `python3`, whichever you have (on Windows, `uv` or `pipx`).

Installing, drawing the bar and undo are tested on Linux, macOS and Windows. A live Claude Code window has only
been checked on Linux.

### Windows

Claude Code runs the bar through Git Bash, which comes with Git for Windows. Get the three things it needs:

```powershell
winget install Git.Git
winget install jqlang.jq
winget install astral-sh.uv
```

Then open a **new** window, so they are found. In Git Bash, paste the command from Option 2. Or, in PowerShell:

```powershell
& "C:\Program Files\Git\bin\bash.exe" -lc "curl -fsSL https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh | bash"
```

### macOS

Get GNU sed first, then use either option above. Without it you see claude-statusbar's normal bar.

```bash
brew install gnu-sed jq
```

## Commands

`cs` is claude-statusbar's own command. If another program on your computer is also called `cs`, type
`claude-statusbar` instead.

**Change the look**

| To get | Run |
| --- | --- |
| A menu to pick from | `cs theme` |
| Classic | `cs config set style classic` |
| Aurora blocks | `cs config set style aurora && cs config set bar_glyph block` |
| Aurora thin | `cs config set style aurora && cs config set bar_glyph thin` |

**Show more** (off until you turn it on; use `false` to turn it off again)

| Shows | Run |
| --- | --- |
| Cost of this session, `$ 1.23` | `cs config set show_cost true` |
| Time spent in this session, `12m` | `cs config set show_duration true` |
| Commits ahead and behind, `↑2↓1` | `cs config set show_ahead_behind true` |

**Warning colours.** A bar turns redder at 70% and red at 90%. Change the two levels with
`cs config set warning_threshold 70` and `cs config set critical_threshold 90`. The first has to stay below the
second.

**Check on things**

| To see | Run |
| --- | --- |
| Why the bar is missing or wrong | `cs doctor` |
| Your settings | `cs config show` |
| The looks the tool has | `cs styles` |
| A preview of the tool's own looks (not this one) | `cs preview` |
| The version | `cs --version` |

**Inside Claude Code.** Run `cs install-commands` once, and you get `/statusbar`, `/statusbar-style`,
`/statusbar-preview` and `/statusbar-doctor`.

**Update.** Run the install command again. It keeps your look and warning levels.

> [!WARNING]
> `cs config reset` and `/statusbar-reset` erase this look's settings; run the install command again to get them
> back. `cs upgrade` fetches a newer claude-statusbar, which may change its output and break parts of the look.

## Before and after

claude-statusbar's classic look:

<img src="docs/screenshots/before.png" alt="claude-statusbar classic look, with emoji, forecast, cache countdown and holiday notice" width="900">

With claude-statusbar-quiet:

<img src="docs/screenshots/classic.png" alt="The same data in the quiet look" width="900">

- Removes emoji and the holiday usage notice.
- Says `(worktree)` after the folder only when you are in a linked git worktree.
- Marks the branch with `⑂`.
- Removes the dot that marks uncommitted changes. The ahead and behind arrows stay.
- Turns off some extras: the usage forecast, cache countdown, version number, per-model limits and to-do count.
- Adds space, and uses `│` between parts.
- Fills the used part of each bar with one flat colour. It still turns red as a limit gets close.
- Shows `model · effort · used / total`.
- Puts the folder before the branch on the second line, inside and outside git.

## What it shows

| Part | Example | Meaning |
| --- | --- | --- |
| `5h` | `36%  3h 18m` | How much of your 5-hour rate limit is used, and when it resets |
| `7d` | `18%  4d 08h` | The same for your weekly limit |
| Model | `Sonnet 5.6 · high` | The model and its effort level |
| Context | `20.8k / 1.0M` | Token usage out of the context window |
| Project | `demo-app  ⑂ main` | Folder and git branch |
| Worktree | `demo-app (worktree)` | You are in a second working folder of the repository, not the main one |
| Lines | `+6 -1` | Lines added and removed in this session |

## Undo

```bash
curl -fsSL https://github.com/bharathselvas/claude-statusbar-quiet/releases/latest/download/install.sh | bash -s -- --uninstall
```

It puts back your old status line and the claude-statusbar settings you had. claude-statusbar itself stays
installed, and the command prints how to remove it.

## FAQ

<details>
<summary><b>Is it safe to run a script from the internet?</b></summary>

Read [`install.sh`](install.sh) first; Option 1 has Claude Code do that for you. It never runs `sudo`.
</details>

<details>
<summary><b>What exactly does the installer change?</b></summary>

1. Installs claude-statusbar 3.57.1, only if you do not have it.
2. Sets 16 of that tool's settings in `~/.claude/claude-statusbar.json`.
3. Copies `claude_statusbar_quiet.sh` to `~/.claude/`.
4. Sets the `statusLine` key in `~/.claude/settings.json`. Your other settings stay as they are.

What was there before is saved in `~/.claude/claude-statusbar-quiet-backup/`.
</details>

<details>
<summary><b>Does it work on Windows and macOS?</b></summary>

Installing, the bar and undo are tested on both, on GitHub's machines. A live Claude Code window has not been
tried on either, so please [open an issue](https://github.com/bharathselvas/claude-statusbar-quiet/issues) if
something looks off. macOS needs GNU sed (`brew install gnu-sed`).
</details>

<details>
<summary><b>I see an empty box instead of <code>⑂</code>.</b></summary>

Your font does not have that symbol. In `~/.claude/claude_statusbar_quiet.sh`, find the line `s/⎇/⑂/'` near the
end and change its `⑂` to `⎇`, or any symbol you like. Running the installer again brings the `⑂` back.
</details>

<details>
<summary><b>Which claude-statusbar version do I need?</b></summary>

It was tested with **3.57.1**. If you already have another version, the installer keeps it and tells you. A newer
one may change its output and break parts of the look.
</details>

<details>
<summary><b>Why are automatic updates turned off?</b></summary>

So an update cannot break the look without warning. It also means you get the tool's fixes only when you upgrade
it yourself.
</details>

<details>
<summary><b>I set it up by hand before. Can I run the installer?</b></summary>

Yes. It has no record of what you had before your manual setup, so undo returns claude-statusbar's settings to
their defaults and removes the status line.
</details>

<details>
<summary><b>I use an API key, not a subscription.</b></summary>

The 5h and 7d limits need a Claude subscription. Without one claude-statusbar draws a different layout, which
this look has not been tested with.
</details>

<details>
<summary><b>Can I install it by hand?</b></summary>

**1.** Install claude-statusbar:

```bash
uv tool install claude-statusbar==3.57.1    # or: pipx install claude-statusbar==3.57.1
```

**2.** Apply the settings the script expects, in this order (the upper warning level has to be saved first):

```bash
cs config set style classic
cs config set critical_threshold 90
cs config set warning_threshold 70
cs config set color_ok '#d97757'
cs config set color_warn '#df5849'
cs config set color_hot '#e5383b'
cs config set narrow_layout drop
cs config set looks_seen 1
cs config set show_version false
cs config set show_forecast false
cs config set show_projection false
cs config set show_cache_age false
cs config set show_language false
cs config set show_todos false
cs config set show_per_model false
cs config set auto_upgrade false
```

Keep `color_ok` at `#d97757`: the script recognises parts of the bar by that colour.

**3.** Copy the script. Keep `claude_statusbar` in the file name, or the tool adds a "status line taken over"
warning:

```bash
git clone https://github.com/bharathselvas/claude-statusbar-quiet
cp claude-statusbar-quiet/claude_statusbar_quiet.sh ~/.claude/
```

**4.** In `~/.claude/settings.json`, set the status line. This replaces the one you have, so note it first:

```json
"statusLine": {
  "type": "command",
  "command": "bash ~/.claude/claude_statusbar_quiet.sh",
  "refreshInterval": 1
}
```

**To go back by hand,** set the command to `cs render`, and return the tool's settings to their defaults:

```bash
for k in warning_threshold critical_threshold style bar_glyph color_ok color_warn color_hot \
         narrow_layout looks_seen show_version show_forecast show_projection show_cache_age \
         show_language show_todos show_per_model auto_upgrade; do
  cs config unset "$k"
done
```
</details>

## How it works

Claude Code runs the script about once a second. The script runs `cs render`, then rewrites the text and colour
codes with `sed`. claude-statusbar cannot put the effort level beside the model, so the script reads it from the
data Claude Code sends. None of claude-statusbar's files are changed.

## Tests

```bash
bash test/run.sh        # the look, on saved output
bash test/install.sh    # the installer with stand-ins, in a throwaway folder
bash test/e2e.sh        # a real install, bar and undo, in a throwaway folder
```

They need `jq` and `perl`, `run.sh` also needs `python`, and macOS needs GNU sed. Only `e2e.sh` uses the network
and installs claude-statusbar. GitHub runs them on Linux, macOS and Windows on every push (`install.sh` on Linux
and macOS only). The `.raw` files in `test/samples/` are real output from claude-statusbar 3.57.1 for a made-up
project.

## Credit

[claude-statusbar](https://github.com/leeguooooo/claude-code-usage-bar): MIT License, Copyright (c) 2024
leeguooooo ([licence](https://github.com/leeguooooo/claude-code-usage-bar/blob/main/LICENSE)). Built by
郭立 (Guo Li). The samples in `test/samples/` are its output.

## Contributors

- [bharathselvas](https://github.com/bharathselvas): made and maintains this look.
- [Claude](https://claude.com/claude-code), Anthropic's AI, through Claude Code: helped write the code, the tests
  and this README.

## Licence

This project is [MIT](LICENSE).

<p align="right"><a href="#top">Back to top</a></p>
