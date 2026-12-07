# List available recipes
default:
  @just --list

# Run all linters and formatters
ci: lint-lua lint-shell lint-zsh format-lua format-shell format-prettier

# Run all tests
test: test-install

# Test that install.sh reproduces every declared symlink (sandboxed, offline)
test-install:
  bash tests/install_test.sh

# Run all linters
lint: lint-lua lint-shell lint-zsh

# Run all formatters in check mode
format: format-lua format-shell format-prettier

# Lint Lua files with luacheck
lint-lua:
  #!/usr/bin/env bash
  set -euo pipefail
  files=$(git ls-files '*.lua')
  [ -z "$files" ] && exit 0
  luacheck $files

# Lint shell scripts with shellcheck
lint-shell:
  #!/usr/bin/env bash
  set -euo pipefail
  files=$(git ls-files '*.sh')
  [ -z "$files" ] && exit 0
  shellcheck $files

# Check zsh syntax
lint-zsh:
  #!/usr/bin/env bash
  set -euo pipefail
  files=$(git ls-files 'zsh/*')
  [ -z "$files" ] && exit 0
  # zsh -n only parses its first argument and treats the rest as positional
  # parameters, so each file has to be checked on its own.
  status=0
  for file in $files; do
    zsh -n "$file" || status=1
  done
  exit "$status"

# Check Lua formatting with stylua
format-lua:
  #!/usr/bin/env bash
  set -euo pipefail
  files=$(git ls-files '*.lua')
  [ -z "$files" ] && exit 0
  stylua --check $files

# Check shell and zsh formatting with shfmt
format-shell:
  #!/usr/bin/env bash
  set -euo pipefail
  # zsh/completions holds generated scripts that keep their upstream layout.
  files=$(git ls-files '*.sh' 'zsh/*' ':!zsh/completions')
  [ -z "$files" ] && exit 0
  # The style lives in .editorconfig, which shfmt ignores as soon as it is
  # given any style flag.
  shfmt -d $files

# Check Markdown, JSON and YAML formatting with prettier
format-prettier:
  #!/usr/bin/env bash
  set -euo pipefail
  files=$(git ls-files '*.md' '*.json' '*.jsonc' '*.yml' '*.yaml')
  [ -z "$files" ] && exit 0
  prettier --check $files

# Point every OpenCode git project at opencode/worktree-start.sh
opencode-worktree-start:
  opencode/sync-worktree-start.sh

# Print a ZMK keyboard's keymap over Bluetooth
zmk-dump keymap="zmk/tofu60.json":
  zmk/studio.sh dump "{{keymap}}"

# Check that a ZMK keyboard has every binding in its keymap file
zmk-check keymap="zmk/tofu60.json":
  zmk/studio.sh check "{{keymap}}"

# Write a keymap file's bindings to its ZMK keyboard over Bluetooth
zmk-apply keymap="zmk/tofu60.json":
  zmk/studio.sh apply "{{keymap}}"
