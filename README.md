# tmux-open-path

**Double-click a file path anywhere in a tmux pane → it opens in your editor in a split.**

Click a path your tools printed — a build error, a `grep` hit, an LLM's `src/foo.ts:42`
reference — and it opens in nvim (or any vim-family editor) in a new split, jumping straight
to the line. No IDE, no mouse-integration plugin, no special terminal.

It's a single ~70-line shell script plus two lines in your `~/.tmux.conf`.

```
some log line: src/app/server.ts:128  failed to bind
                    └── double-click here ──┐
                                            ▼
            ┌───────────────────────┬───────────────────────┐
            │ your shell / logs     │ nvim  src/app/server.ts│
            │                       │ 128 → cursor here       │
            └───────────────────────┴───────────────────────┘
```

## Why

Terminals that "open files on click" rely on the **emulator's** semantic-click / OSC 8
features (iTerm2, WezTerm, Kitty…). Inside `tmux` — and especially on Windows Terminal — that
support is patchy or absent.

`tmux-open-path` does it entirely inside tmux, so it works in **any** terminal, including plain
Windows Terminal on WSL.

## Requirements

- `tmux` ≥ 3.0 (needs the `mouse_x` / `mouse_y` format variables)
- `bash`, `awk`, `sed`, `grep` (all standard)
- An editor that takes `+LINE file` — `nvim` (default), `vim`, or `vi`

## Install

```sh
git clone https://github.com/AppLoidx/tmux-open-path.git
cd tmux-open-path
./install.sh                 # copies the script to ~/.local/bin
# or: PREFIX=~/bin ./install.sh
```

Then add to `~/.tmux.conf`:

```tmux
set -g mouse on
bind -n DoubleClick1Pane   run-shell -b "tmux-open-path h #{mouse_x} #{mouse_y} '#{pane_current_path}' #{pane_id}"
bind -n M-DoubleClick1Pane run-shell -b "tmux-open-path v #{mouse_x} #{mouse_y} '#{pane_current_path}' #{pane_id}"
```

> Use the full path to the script (e.g. `~/.local/bin/tmux-open-path`) if your bin dir isn't on
> tmux's `PATH`. `install.sh` prints the exact lines for your install location.

Reload tmux:

```sh
tmux source-file ~/.tmux.conf
```

## Usage

| Gesture                | Action                                      |
| ---------------------- | ------------------------------------------- |
| **Double-click** a path | Open in a **side-by-side** split (`tmux -h`) |
| **Alt + double-click** a path | Open in a **top/bottom** split (`tmux -v`) |
| Double-click anything else | Normal tmux select-word (unchanged) |

`path:42` and `` `path:42` `` jump to line 42. Wrapping punctuation (`` ` ``, quotes,
`()[]{}<>`) is stripped. Relative paths resolve against the pane's current directory; absolute
and `~/` paths work too.

## Configuration

**Editor** — set in your shell environment (export so tmux inherits it):

```sh
export TMUX_OPEN_EDITOR=vim      # default: nvim
```

**Split direction** — the first script argument is the split: `h` = side-by-side, `v` =
top/bottom. Swap the letters in the two bind lines to taste.

**Prefer plain double-click for top/bottom?** Just swap `h` and `v` in the binds.

**Alt modifier not passing through your terminal?** Use right-double-click instead — no
modifier needed:

```tmux
bind -n DoubleClick3Pane run-shell -b "tmux-open-path v #{mouse_x} #{mouse_y} '#{pane_current_path}' #{pane_id}"
```

## How it works

1. tmux owns mouse events (`set -g mouse on`). `DoubleClick1Pane` is a key in tmux's table.
2. The binding hands the script the click **column** (`mouse_x`), **row** (`mouse_y`), the
   pane's cwd, and the pane id — only integers and the pane id, never the raw line text, so
   arbitrary on-screen characters can't break shell quoting.
3. The script runs `tmux capture-pane -p`, takes the clicked row, and (in `awk`) extracts the
   whitespace-delimited token sitting under the click column. Splitting on whitespace — rather
   than tmux's `mouse_word` — keeps full paths intact regardless of `word-separators`.
4. It strips wrapping punctuation, peels off a `:line` suffix, and resolves the path in order:
   against the pane cwd → the enclosing git work tree → a **unique suffix match** among the
   repo's tracked + untracked files (so a path printed relative to the project root still opens,
   even from another sub-directory) → a depth-bounded `find`. On a unique hit it runs
   `tmux split-window` with your editor; otherwise it falls back to normal select-word.

## Testing

The script has two test hooks so you can verify parsing without a real click:

```sh
# Point the column (5) at a path that exists in the current directory:
TMUX_OPEN_DRYRUN=1 TMUX_OPEN_TESTLINE="open README.md:5 now" \
  tmux-open-path h 5 0 "$PWD" %0
# -> OPEN split=-h editor=nvim abs=$PWD/README.md line=5 cwd=$PWD
```

- `TMUX_OPEN_DRYRUN=1` prints the action instead of opening.
- `TMUX_OPEN_TESTLINE=...` supplies the clicked line instead of capturing the pane.
- The path must exist (relative to `cwd`); otherwise it reports `FALLBACK select-word`, exactly
  as a real click would.

## Troubleshooting

- **Nothing happens** — confirm `set -g mouse on`, that `tmux-open-path` is on tmux's PATH (or
  use an absolute path in the bind), and `tmux -V` ≥ 3.0.
- **Nothing opened on a path you can see** — if the same filename exists in several places in
  the repo the match is ambiguous and it deliberately won't guess. Click a more specific path
  (with some leading directories) or an absolute one.
- **Alt+double-click does nothing** — your terminal may not forward the Alt modifier with mouse
  events; switch that bind to `DoubleClick3Pane` (right-double-click).

## Limitations

- A basename that exists in multiple places in the repo is ambiguous and won't open (by design).
- A path that wraps across two terminal rows reads only the clicked row.
- Line-number jumping assumes a vim-family `+LINE` flag.

## License

[MIT](LICENSE)
