#!/bin/bash
set -e
DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Installing dotfiles..."
mkdir -p ~/.config

# link_file <src> <dest>
# Creates a symlink dest -> src, replacing any existing symlink with the wrong
# target. Reports already-linked when target matches. A pre-existing real
# file/dir at dest (e.g. ~/.config/karabiner created by Karabiner-Elements
# before install) is moved aside to dest.bak first, so we never link inside it
# or clobber it.
link_file() {
  local src="$1" dest="$2"
  local label="${dest/#${HOME}/~}"
  if [[ -L "${dest}" ]] && [[ "$(readlink "${dest}")" == "${src}" ]]; then
    echo "✓ ${label} already linked"
    return
  fi
  if [[ -e "${dest}" ]] && [[ ! -L "${dest}" ]]; then
    if [[ -e "${dest}.bak" ]]; then
      echo "✗ ${label} is a real path and ${label}.bak already exists; move it aside manually" >&2
      exit 1
    fi
    mv "${dest}" "${dest}.bak"
    echo "✓ Backed up ${label} -> ${label}.bak"
  fi
  ln -sfn "${src}" "${dest}"
  echo "✓ Linked ${label}"
}

# Ensure ~/dotfiles resolves to this repo. Several configs reference the repo by
# the absolute path ~/dotfiles (tmux source-file, git include path, ghostty
# config-file, fastfetch source, zsh sources) and those tools cannot resolve the
# path dynamically. Cloning elsewhere therefore breaks them unless ~/dotfiles
# points here. Done explicitly (not via link_file) so an existing real ~/dotfiles
# directory is never clobbered.
DOTFILES_LINK="${HOME}/dotfiles"
if [[ "${DOTFILES_DIR}" != "${DOTFILES_LINK}" ]]; then
  if [[ -L "${DOTFILES_LINK}" ]] && [[ "$(readlink "${DOTFILES_LINK}")" == "${DOTFILES_DIR}" ]]; then
    echo "✓ ~/dotfiles already linked"
  elif [[ -e "${DOTFILES_LINK}" ]]; then
    echo "✗ ~/dotfiles exists and is not this repo; configs expect the repo at ~/dotfiles" >&2
    exit 1
  else
    ln -s "${DOTFILES_DIR}" "${DOTFILES_LINK}"
    echo "✓ Linked ~/dotfiles -> ${DOTFILES_DIR}"
  fi
fi

# Symlink configs in .config directory
configs=(
  "nvim"
  "tmux"
  "gh"
  "ghostty"
  "fastfetch"
  "karabiner"
  "yazi"
  "rex"
)

for config in "${configs[@]}"; do
  link_file "${DOTFILES_DIR}/${config}" "${HOME}/.config/${config}"
done

# Git configuration (special case - goes in home directory)
link_file "${DOTFILES_DIR}/git/gitconfig" "${HOME}/.gitconfig"

# Git ignore file
link_file "${DOTFILES_DIR}/git/ignore" "${HOME}/.gitignore_global"

# eza theme (single file, not a whole-dir config). Points at the vendored
# tokyonight-moon theme so `eza`/`ls` output matches the rest of the palette.
mkdir -p "${HOME}/.config/eza"
link_file "${DOTFILES_DIR}/themes/tokyonight-moon/eza/tokyonight_moon.yml" "${HOME}/.config/eza/theme.yml"

# Shell configuration (symlink to home directory)
shell_configs=(
  "zshrc:.zshrc"
  "zprofile:.zprofile"
  "zshenv:.zshenv"
)

for entry in "${shell_configs[@]}"; do
  shell_src="${entry%%:*}"
  shell_dest="${entry##*:}"
  link_file "${DOTFILES_DIR}/zsh/${shell_src}" "${HOME}/${shell_dest}"
done

# Claude Code reads AGENTS.md only at project level; its user-level file is
# ~/.claude/CLAUDE.md, so that link keeps the CLAUDE.md name.
mkdir -p "${HOME}/.claude" "${HOME}/.config/opencode" "${HOME}/.codex"
link_file "${DOTFILES_DIR}/opencode/AGENTS.md" "${HOME}/.claude/CLAUDE.md"
link_file "${DOTFILES_DIR}/opencode/AGENTS.md" "${HOME}/.config/opencode/AGENTS.md"
link_file "${DOTFILES_DIR}/opencode/AGENTS.md" "${HOME}/.codex/AGENTS.md"

# Skills follow the Agent Skills standard, so they are shared rather than
# client-specific. Each client gets its own native location instead of reading
# another client's: Claude Code uses ~/.claude/skills, Codex uses
# ~/.agents/skills, and OpenCode uses ~/.config/opencode/skills. OpenCode also
# scans the other two as compatibility sources, but it keys skills by ID, so the
# same directory linked three times still resolves to a single skill. Link each
# skill individually; those directories also hold skills installed by other
# tools.
skill_roots=(
  "${HOME}/.claude/skills"
  "${HOME}/.agents/skills"
  "${HOME}/.config/opencode/skills"
)
mkdir -p "${skill_roots[@]}"
for skill_dir in "${DOTFILES_DIR}/opencode/skills"/*/; do
  skill_name="$(basename "${skill_dir}")"
  for skill_root in "${skill_roots[@]}"; do
    link_file "${skill_dir}" "${skill_root}/${skill_name}"
  done
done

# OpenCode configuration. v2 splits settings into the server config
# (opencode.jsonc) and the terminal client config (cli.json).
mkdir -p "${HOME}/.config/opencode"
opencode_files=(
  "opencode.jsonc"
  "cli.json"
)
for file in "${opencode_files[@]}"; do
  link_file \
    "${DOTFILES_DIR}/opencode/${file}" \
    "${HOME}/.config/opencode/${file}"
done

# OpenCode agents configuration.
opencode_agent_dir="${HOME}/.config/opencode/agents"
mkdir -p "${opencode_agent_dir}"

for agent_file in "${DOTFILES_DIR}/opencode/agents/"*.md; do
  [[ -f "${agent_file}" ]] || continue
  agent_name="$(basename "${agent_file}")"
  link_file "${agent_file}" "${opencode_agent_dir}/${agent_name}"
done

# OpenCode v2 accepts the upstream TokyoNight extra's legacy theme format.
mkdir -p "${HOME}/.config/opencode/themes"
link_file \
  "${DOTFILES_DIR}/themes/tokyonight-moon/opencode/tokyonight_moon.json" \
  "${HOME}/.config/opencode/themes/tokyonight-moon.json"

# OpenCode stores each project's worktree start command in its database, so it
# is synced through the API instead of linked. Skipped until OpenCode and jaq
# are installed, which also keeps the sandboxed install test offline.
if command -v opencode &>/dev/null && command -v jaq &>/dev/null; then
  "${DOTFILES_DIR}/opencode/sync-worktree-start.sh"
fi

# herdr configuration. Only config.toml is linked, not the directory: herdr
# keeps its logs and session state in ~/.config/herdr.
mkdir -p "${HOME}/.config/herdr"
link_file "${DOTFILES_DIR}/herdr/config.toml" "${HOME}/.config/herdr/config.toml"

# fzf-git.sh (sourced by zshrc; no Homebrew formula available)
FZF_GIT_DIR="${HOME}/.local/share/fzf-git.sh"
if [[ -d "${FZF_GIT_DIR}" ]]; then
  echo "✓ fzf-git.sh already installed"
else
  mkdir -p "$(dirname "${FZF_GIT_DIR}")"
  git clone --depth 1 https://github.com/junegunn/fzf-git.sh.git "${FZF_GIT_DIR}"
  echo "✓ Cloned fzf-git.sh"
fi

# tmux plugin manager (tpm) + declared plugins (resurrect/continuum session persistence)
TPM_DIR="${HOME}/.config/tmux/plugins/tpm"
if [[ -d "${TPM_DIR}" ]]; then
  echo "✓ tpm already installed"
else
  mkdir -p "$(dirname "${TPM_DIR}")"
  git clone --depth 1 https://github.com/tmux-plugins/tpm.git "${TPM_DIR}"
  echo "✓ Cloned tpm"
fi
if command -v tmux &>/dev/null; then
  "${TPM_DIR}/bin/install_plugins" >/dev/null && echo "✓ tmux plugins installed"
fi

# Restore Neovim plugins (Neovim's own colorscheme only; terminal/app themes are
# vendored under themes/ via themes/sync.sh and no longer depend on this step)
if command -v nvim &>/dev/null; then
  echo "Restoring Neovim plugins..."
  nvim --headless "+Lazy! clean" "+Lazy! restore" +qa
  echo "✓ Neovim plugins restored"
fi

# bat theme: bat needs the tmTheme copied into its themes dir + a cache rebuild
# (it can't read an arbitrary path). Sourced from the vendored copy so it works
# without the nvim plugin. Used by standalone `bat` (BAT_THEME) and by delta,
# which calls bat under the hood (syntax-theme = tokyonight_moon).
TOKYONIGHT_BAT_THEME="${DOTFILES_DIR}/themes/tokyonight-moon/bat/tokyonight_moon.tmTheme"
BAT_THEMES_DIR="${HOME}/.config/bat/themes"
if command -v bat &>/dev/null && [[ -f "${TOKYONIGHT_BAT_THEME}" ]]; then
  mkdir -p "${BAT_THEMES_DIR}"
  # Re-copy + rebuild when the vendored theme changes (e.g. after themes/sync.sh).
  if ! cmp -s "${TOKYONIGHT_BAT_THEME}" "${BAT_THEMES_DIR}/tokyonight_moon.tmTheme"; then
    cp "${TOKYONIGHT_BAT_THEME}" "${BAT_THEMES_DIR}/"
    bat cache --build >/dev/null
    echo "✓ Installed bat theme tokyonight_moon"
  else
    echo "✓ bat theme tokyonight_moon already installed"
  fi
fi

echo "Dotfiles installed successfully!"
