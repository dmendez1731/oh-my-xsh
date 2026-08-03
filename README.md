# Oh My Xsh

A zsh framework with no third-party code in it. Every feature here — including
the syntax highlighting and the inline autosuggestions — is written against
zsh's own builtins and the modules that ship inside zsh itself
(`zsh/datetime`, `zsh/parameter`, `zsh/terminfo`, `zsh/complist`, `zsh/zutil`).

Nothing is vendored, nothing is cloned at install time, and there is no
updater phoning home.

```
~/code/project  main ✚2 ⇡1                                    3.4s  14:22
❯
```

Interactive startup: **~35 ms**.

## Install

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/dmendez1731/oh-my-xsh/main/tools/install.sh)"
```

That clones the repo to `~/.oh-my-xsh`, backs up your existing `~/.zshrc`, and
appends four lines to it — everything already in your `.zshrc` keeps working.
Re-running it updates an existing install rather than complaining.

If piping a script from the internet into a shell makes you uneasy — reasonable
— read it first, or do the same thing by hand:

```sh
git clone https://github.com/dmendez1731/oh-my-xsh.git ~/.oh-my-xsh
cat >> ~/.zshrc <<'EOF'

export OMX_DIR="$HOME/.oh-my-xsh"
source "$OMX_DIR/omx.zsh"
source "$OMX_DIR/zshrc"
EOF
```

Then `exec zsh`.

Requires zsh 5.8 or newer; 5.9+ is recommended, since per-consumer
`region_highlight` tagging needs it.

### Installer options

| | |
|---|---|
| `--unattended` | No prompts, and never touches your login shell |
| `--no-chsh` | Install, but leave the login shell alone |
| `--keep-zshrc` | Do not modify `~/.zshrc`; print the lines instead |
| `OMX_DIR=~/elsewhere` | Install somewhere other than `~/.oh-my-xsh` |
| `BRANCH=dev` | Track a different branch |

### Uninstall

```sh
sh ~/.oh-my-xsh/tools/uninstall.sh
```

Removes its block from `~/.zshrc`, offers to restore the `.zshrc` you had
before it, and deletes the framework. Your history and dirjump database live in
`~/.cache/oh-my-xsh` and are kept unless you pass `--purge`.

## Layout

| Path | What lives there |
|---|---|
| `omx.zsh` | The loader and the `omx` command |
| `zshrc` | Your configuration — which plugins, which theme |
| `core/` | Always-on settings, sourced in filename order |
| `lib/` | Shared machinery plugins and themes build on |
| `plugins/` | Opt-in features |
| `themes/` | Prompts |
| `functions/` | Autoloaded functions, one per file |
| `completions/` | Custom `_completions` |
| `custom/` | Anything you drop here is sourced last |

## The `omx` command

| Command | |
|---|---|
| `omx list` | Loaded plugins and what each cost to load |
| `omx themes` | Available themes |
| `omx theme NAME` | Switch theme, and remember it |
| `omx color` | Choose a colour palette |
| `omx time` | Where startup time went |
| `omx bench [N]` | Measure real interactive startup |
| `omx reload` | Exec a fresh shell |
| `omx edit` | Edit your config |
| `omx new NAME` | Scaffold a plugin |
| `omx doctor` | Health check, including `compaudit` |

## Writing a plugin

`omx new mine` creates `plugins/mine/mine.plugin.zsh`. Add `mine` to
`omx_plugins` in `zshrc`. A plugin directory's `functions/` and `completions/`
subdirectories are added to `$fpath` automatically.

Slow things do not belong at startup. Two escape hatches:

```zsh
omx_defer 'source /some/slow/thing.sh'      # runs after the first prompt
omx_lazy kubectl 'source <(kubectl completion zsh)'   # runs on first use
```

## Plugins

- **autosuggest** — inline suggestion from history, in grey. A single
  `zle-line-pre-redraw` hook rather than thirty wrapped widgets; matches come
  from zsh's `$history` array with `${(b)…}` escaping the pattern.
  → accepts, alt-→ accepts a word, alt-enter runs it.
- **highlight** — syntax highlighting. `${(z)…}` tokenizes, tokens are mapped
  back to buffer offsets, and command words are resolved against
  `$commands`/`$functions`/`$builtins`/`$aliases`/`$reswords`, so nothing forks.
  Unknown commands go red; strings, options, operators, globs, variables and
  existing paths each get their own colour; unbalanced quotes light up the line.
- **dirjump** — `j <pattern>` jumps by frecency (frequency × recency), with the
  database maintained by a `chpwd` hook. Also `j -l`, `jrm`, `jclean`.
- **git** — ~50 aliases, plus `groot`, `gmain`, `gsm`, `gdm`, `gac`, `gundo`,
  `gbr`, `gprune`.
- **aliases** — listing/navigation/safety aliases, global aliases (`G` `L` `H`
  `J`), suffix aliases so `foo.json` opens your editor.
- **macos** — Finder, clipboard and brew helpers; `cdf`, `ql`, `cpwd`.
- **sudo** — Esc Esc toggles `sudo` on the current line.
- **title** — terminal title follows your directory and running command.

## Themes

`omx` (two-line, the default), `minimal`, `classic`.

```sh
omx themes           # list them, marking the active one
omx theme classic    # switch, and keep it in new shells
omx theme reset      # back to the OMX_THEME in zshrc
```

A switch persists: it is recorded in `custom/theme.zsh`, which is gitignored and
sourced last. The `OMX_THEME` in `zshrc` is the default for a fresh install, and
is a tracked file — writing your personal choice there would show up as a
repository change every time you changed your mind.

The git segment is shared: any theme can call `omx_git_prompt` and get the
async status for free. `lib/git-info.zsh` runs one
`git status --porcelain=v2` in a process substitution, watches the read end
with `zle -F`, and fires `reset-prompt` when the answer lands — so the prompt
never waits on a slow repository. It reports branch or detached SHA,
ahead/behind, staged, unstaged, untracked, conflicts, stashes, and any
in-progress rebase / merge / cherry-pick / bisect.

## Colours

```sh
omx color
```

Five palettes, each previewed using **your** prompt — whichever theme you have
selected, in your current directory, with your real git status. Press a number
to take one. That is the whole interface.

```
  1  default  cyan, green and amber — the original  (current)
     ~/code/project main ✚2
     ❯ git commit -m 'a message'  --suggested

  2  warm  orange, rose and sand
     ~/code/project main ✚2
     ❯ git commit -m 'a message'  --suggested

  press 1-5 to use one, anything else to keep what you have
  > 
```

`default`, `warm`, `cool`, `mono`, `vivid`. Or skip the menu:

```sh
omx color cool     # apply one by name
omx color list     # show them without the prompt
omx color reset    # back to default
```

Each palette sets the twelve prompt colours, and the seventeen
syntax-highlighting styles are *derived* from those same hues — so the prompt
and the command line can never drift out of agreement. Your choice is written
to `custom/colors.zsh`, which is gitignored and sourced after everything else,
so it survives new shells without touching the repository.

The previews are real, not mocked: `${(e)PROMPT}` performs exactly the
expansion `prompt_subst` does, with the candidate palette swapped in and then
restored.

For finer control than five palettes, edit `custom/colors.zsh` directly —
anything you set there wins, since it loads last:

```zsh
OMX_COLOR+=( path 141 git 82 )
OMX_HL_STYLES+=( quoted 'fg=229,bold' )
```

There is an automatic fallback to the eight basic colours when
`$terminfo[colors]` says the terminal cannot do 256, and an ASCII glyph
fallback outside UTF-8 locales.

## Settings

Set these before `omx_init` runs:

| Variable | Default | |
|---|---|---|
| `OMX_THEME` | `omx` | Prompt |
| `OMX_VI` | `0` | vi keybindings instead of emacs |
| `OMX_ASCII` | auto | Plain-text glyphs |
| `OMX_NERD_FONT` | `0` | Use the  branch icon (needs a patched font) |
| `OMX_GIT_ASYNC` | `1` | Collect git status off the prompt's critical path |
| `OMX_GIT_UNTRACKED` | `normal` | `no` is much faster in huge repositories |
| `OMX_PROMPT_DURATION_MIN` | `2` | Seconds before a command's duration is shown |
| `OMX_SUGGEST_STYLE` | `fg=242` | Colour of the inline suggestion |

## Notes

- History lives in `$OMX_CACHE_DIR/history` (outside this repository), 100k
  entries, shared between shells, deduplicated, with junk commands dropped by a
  `zshaddhistory` hook.
- `compinit` uses a cached, byte-compiled dump that is rebuilt at most once a
  day. `omx doctor` runs `compaudit` for you.
- `no_clobber` is on: `>` will not overwrite an existing file. Use `>|`.
- `up <name>` walks *ancestors* only, so it will not match the directory you
  are already standing in.
