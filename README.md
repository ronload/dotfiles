<p align="center">
  <img src="assets/readme-banner.png" alt="dotfiles banner" />
</p>

# dotfiles

[![License](https://img.shields.io/github/license/ronload/dotfiles?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS-lightgrey?style=flat-square)](https://www.apple.com/macos)
[![Theme](https://img.shields.io/badge/theme-TokyoNight%20Moon-82aaff?style=flat-square)](https://github.com/folke/tokyonight.nvim)

Personal configuration files for my macOS development environment, centered on Neovim, Zsh, and Ghostty.

## Requirements

- macOS
- No other prerequisites — `setup.sh` installs Homebrew and everything else from `Brewfile`.

## Quick Start

```bash
git clone https://github.com/ronload/dotfiles.git ~/dotfiles
cd ~/dotfiles
./setup.sh
```

`setup.sh` installs Homebrew, Rust, and every package in `Brewfile`, then hands off to `install.sh` to symlink configs, clone `fzf-git.sh`, and restore Neovim plugins. Each step is idempotent and safe to re-run.

## What's Included

- **nvim**: Neovim with lazy.nvim and TokyoNight Moon
- **zsh**: Zsh shell (zshrc, zprofile, zshenv, aliases, prompt, abbreviations)
- **ghostty**: Ghostty terminal
- **git**: Git global config (with conditional work identity include)
- **gh**: GitHub CLI
- **fastfetch**: System info with a custom colored-bar module
- **karabiner**: Karabiner-Elements keyboard customization
- **zmk**: Tofu60 keymap changes and the Bluetooth client that applies them
- **yazi**: Terminal file manager
- **herdr**: Agent-aware terminal multiplexer
- **Brewfile**: Homebrew package manifest

## Development

Linting and formatting are driven by [`just`](https://github.com/casey/just). The `justfile` is the single source of truth — GitHub Actions invoke the same recipes on every push and pull request.

```bash
just              # list all recipes
just ci           # run every linter and formatter check
just lint         # run all linters (lua, shell, zsh)
just format       # run all formatter checks (lua, shell, prettier)
just lint-lua     # luacheck on tracked Lua files
just lint-shell   # shellcheck on tracked shell scripts
just lint-zsh     # zsh -n syntax check on zsh/*
just format-lua   # stylua --check
just format-shell # shfmt -d on shell scripts and zsh/*, styled by .editorconfig
just format-prettier # prettier --check on Markdown, JSON and YAML
just test         # run all tests
just test-install # verify install.sh reproduces every declared symlink
just opencode-worktree-start # point OpenCode git projects at the worktree start script
```

All linter recipes operate on `git ls-files`, so untracked files are skipped. Zsh files are validated by `zsh -n` rather than shellcheck, which does not support zsh. Prettier runs with its defaults; files written by tools or copied from upstream are listed in `.prettierignore`. Swift follows `.swift-format` (apply it with `swift format --in-place`); it has no recipe and is not checked in CI.

## Reproduction Tests

`install.sh` linking is verified on every PR (`just test-install`, via [`install-test.yml`](.github/workflows/install-test.yml)): runs `install.sh` against a disposable copy of the repo and a sandbox `$HOME`, then asserts every declared symlink exists, points at the right target, is not broken, and that a second run re-links nothing. Fully offline and isolated; touches neither the real working tree nor the real home directory.

### Repo location and Karabiner

Two details make reproduction location-independent and Karabiner-safe:

- Several configs reference the repo by the absolute path `~/dotfiles` (tmux, git, ghostty, fastfetch, zsh), and those tools cannot resolve the path dynamically. `install.sh` therefore ensures `~/dotfiles` points at the repo, so it can be cloned anywhere; cloning to `~/dotfiles` directly needs no extra link. An existing real `~/dotfiles` that is not this repo is left untouched and the install aborts.
- `~/.config/karabiner` is symlinked as a whole directory rather than just `karabiner.json`, because Karabiner-Elements replaces a symlinked config file on save (per its [docs](https://karabiner-elements.pqrs.org/docs/manual/misc/configuration-file-path/)). A pre-existing real config directory is backed up to `.bak` before linking.

## Keyboard

Key remapping is split by scope, so each change lives in one place:

- **Karabiner** (`karabiner/karabiner.json`) holds what applies to every keyboard: Caps Lock is Control when held and switches the input source when tapped, Ctrl+B/F/N/P move the cursor Emacs-style, and the tmux prefix Ctrl+S in Ghostty switches to ABC first.
- **Keyboard firmware** holds layout fixes for one keyboard. The Tofu60 (HHKB layout, ZMK firmware) gets `` ` `` at the top right, Backspace below it, and Command next to the space bar; `zmk/tofu60.json` lists these changes against its stock keymap.

```bash
just zmk-check    # compare the keyboard with zmk/tofu60.json
just zmk-apply    # write missing bindings and save them to the keyboard
just zmk-dump     # print the whole keymap
```

The recipes build `zmk/studio-cli`, a small ZMK Studio client, and talk to the keyboard over Bluetooth, so neither a cable nor the ZMK Studio app is needed. macOS asks for Bluetooth access on first use and again after the client is rebuilt. The bindings are stored on the keyboard, so `just zmk-apply` is only needed for a new or reset keyboard.

The Tofu60 also identifies as a pointing device, because its firmware has ZMK mouse keys, and Karabiner ignores pointing devices by default. `karabiner.json` therefore lists its Bluetooth and USB IDs with `"ignore": false`.

## OpenCode Worktrees

OpenCode runs a project's start command inside every worktree it creates. `opencode/worktree-start.sh` uses `git-worktreeinclude` to copy the ignored files listed in the source checkout's `.worktreeinclude` (such as `.env`), and does nothing for a project without one.

The start command is stored per project in OpenCode's database, not in `opencode.jsonc`, so it cannot be symlinked. `install.sh` sets it for every git project OpenCode already knows about. After opening a new project in OpenCode, sync again:

```bash
just opencode-worktree-start
```

A project that already has a different start command keeps it.

## Local Overrides

`git/gitconfig` conditionally includes a work identity for repos under `git@github.com:prinsur/**`:

```gitconfig
[includeIf "hasconfig:remote.*.url:git@github.com:prinsur/**"]
    path = ~/.gitconfig-prinsur
```

This override file is not tracked. Create it manually on each machine:

```bash
cat > ~/.gitconfig-prinsur <<'EOF'
[user]
    email = your-work-email@example.com
EOF
```

Without it, commits to `prinsur/*` repos fall back to the global identity.

## License

Released under the MIT License. See [LICENSE](LICENSE) for details.
