# claude-statusbar-quiet

A quieter look for **[claude-statusbar](https://github.com/leeguooooo/claude-code-usage-bar)** by **郭立 (Guo Li, [leeguooooo](https://github.com/leeguooooo))**.

The limits, reset times, context numbers and speed are all that project's work. This repo only changes how its output looks, and needs it installed. It is unofficial and not endorsed by the author. If you find this useful, please star the original.

## What it looks like

claude-statusbar's classic look:

```
5h[   14%    ]⏰4h14m | 7d[   16%    ]⏰4d08h | Sonnet 5.6(128.4k/1.0M) | 🎁 2× usage · 4d 5h left
worktree (🌳0) ⤷ demo-app ⎇ main · +128 -37
```

With this script:

```
5h  [    14%     ]  4h 14m   │   7d  [    16%     ]  4d 08h   │   Sonnet 5.6 · high · 128.4k / 1.0M
⤷ demo-app  ⎇ main  ·  +128 -37
```

Its other two looks work too (this is aurora blocks; aurora thin uses `━`):

```
5h  ■■■■■■■■■■■■ 14%  4h 14m   │   7d  ■■■■■■■■■■■■ 16%  4d 08h   │   Sonnet 5.6 · high · 128.4k / 1.0M
⤷ demo-app  ⎇ main  ·  +128 -37
```

Colours are not shown here: orange limits, white model and folder, grey times and tokens, blue branch, green and red line counts.

## What it changes

- Removes emoji, the holiday usage notice and the worktree note on the main checkout.
- Adds space, and uses `│` between parts.
- Fills the used part of the classic bars with one flat colour.
- Shows `model · effort · used / total`.
- Puts the folder before the branch on the second line, inside and outside git.

## You need

- Linux. macOS is **untested**; it needs GNU sed (`brew install gnu-sed`). Without GNU sed you get claude-statusbar's normal bar.
- bash and [`jq`](https://jqlang.org)
- claude-statusbar **3.57.1**, the version this was tested with. A newer version may change its output and break parts of the look.

## Install

**1. Install claude-statusbar**

```bash
uv tool install claude-statusbar==3.57.1    # or: pipx install claude-statusbar==3.57.1
```

**2. Apply the settings the script expects**

Run these in this order: the upper warning level has to be saved before the lower one.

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

- Keep `color_ok` at `#d97757`: the script recognises parts of the bar by that colour.
- `auto_upgrade false` stops an update from breaking the look without warning. It also means you get the tool's fixes only when you upgrade yourself.

**3. Copy the script**

```bash
git clone https://github.com/bharathselvas/claude-statusbar-quiet
cp claude-statusbar-quiet/claude_statusbar_quiet.sh ~/.claude/
```

Keep `claude_statusbar` in the file name. Without it the tool adds a "status line taken over" warning.

**4. Point Claude Code at it**

In `~/.claude/settings.json`, set the status line. This replaces the one you have, so note the old value first.

```json
"statusLine": {
  "type": "command",
  "command": "bash ~/.claude/claude_statusbar_quiet.sh",
  "refreshInterval": 1
}
```

To change between the three looks, run `cs theme`. The preview inside that picker shows the tool's own look; the bar in Claude Code shows this one.

## Go back

Set the status line command to `cs render`. To return the tool's settings to their defaults as well:

```bash
for k in warning_threshold critical_threshold style bar_glyph color_ok color_warn color_hot \
         narrow_layout looks_seen show_version show_forecast show_projection show_cache_age \
         show_language show_todos show_per_model auto_upgrade; do
  cs config unset "$k"
done
```

## How it works

Claude Code runs the script about once a second. The script runs `cs render`, then rewrites the text and colour codes with `sed`. claude-statusbar cannot put the effort level beside the model, so the script reads it from the data Claude Code sends. None of claude-statusbar's files are changed.

## Tests

```bash
bash test/run.sh
```

Needs Linux, `jq` and `python3`, not claude-statusbar. The files in `test/samples/` are real output from claude-statusbar 3.57.1 for a made-up project.

## Credit

[claude-statusbar](https://github.com/leeguooooo/claude-code-usage-bar): MIT License, Copyright (c) 2024 leeguooooo ([licence](https://github.com/leeguooooo/claude-code-usage-bar/blob/main/LICENSE)). Built by 郭立 (Guo Li). The samples in `test/samples/` are its output.

## Licence

This script and its tests are [MIT](LICENSE).
