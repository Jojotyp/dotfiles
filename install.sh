#!/usr/bin/env bash
############################
# This script creates symlinks from the home directory to any desired dotfiles in $HOME/dotfiles
############################

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    cat <<'HELP'
Usage:
  ./install.sh [OPTIONS]

Description:
  Link dotfiles and prompt for backups, folders and Codex templates.
  AGENTS.md and config.toml each require separate confirmation.
  Optionally links the global AGENTS.md for Antigravity and Claude Code.

Options:
  -h, --help  Show this help message.

Environment variables:
  CODEX_HOME         Codex configuration directory. Default: ~/.codex.
  CLAUDE_CONFIG_DIR  Claude Code configuration directory. Default: ~/.claude.

Examples:
  Start installation:
    ./install.sh
HELP
    exit 0
fi

# project has to be "~/dotfiles" (/home/USER/dotfiles or on MacOS: /Users/USER/dotfiles)
DIR_DOTFILES="${HOME}/dotfiles"
source "${DIR_DOTFILES}/load/bash_utils.sh"

echo -e "\nStarting installation through install.sh\n========================================"

# list of files/folders to symlink in ${homedir}
files=(bash_aliases bash_logout bash_profile bash_prompt bashrc nanorc profile zprofile zsh_aliases zsh_prompt zshrc)

# change to the dotfiles directory
echo "Changing to the ${DIR_DOTFILES} directory"
cd "${DIR_DOTFILES}" || exit

echo ""

# optionally create backup dir of old dotfiles
if [ ! -d "${HOME}/dotfiles_bak" ]; then
    confirm --default-yes "Create a backup directory \"${HOME}/dotfiles_bak\"?" && mkdir ${HOME}/dotfiles_bak
fi

if [ -d "${HOME}/dotfiles_bak" ]; then
    timestamp=$(date +"%Y-%m-%d_%H-%M-%S")
    confirm --default-yes \
        "Create a backup of old dotfiles in directory \"${HOME}/dotfiles_bak/${timestamp}\" and copy old files?" \
        && \
        mkdir ${HOME}/dotfiles_bak/${timestamp}
fi

echo ""

# create copies of old dotfiles if we just created a new dir for this as ~/dotfiles_bak
for file in "${files[@]}"; do
    # check if the backup directory exists and the dotfile is a regular file
    if [[ -d "${HOME}/dotfiles_bak/${timestamp}" && -f "${HOME}/.${file}" ]]; then
        echo "Copying old dotfile \".${file}\" to \"${HOME}/dotfiles_bak/${timestamp}/\""
        cp -L "${HOME}/.${file}" "${HOME}/dotfiles_bak/${timestamp}/"
    fi
done

echo ""

# create symlinks (will overwrite old dotfiles)
for file in "${files[@]}"; do
    echo "Creating symlink to $file in home directory."
    ln -sf "${DIR_DOTFILES}/.${file}" "${HOME}/.${file}"
done

echo ""

# create Documents folders
if confirm "Do you want to create \"Documents\" folders (i.e. ~/Documents/work)"; then
    echo "Creating ~/Documents folders (if not already existing):"
    mkdir -pv "${HOME}/Documents/Fussball"
    mkdir -pv "${HOME}/Documents/Studium"
    mkdir -pv "${HOME}/Documents/work"
else
    echo "Will not create any \"Documents\" folders."
fi

# create Pictures folders
if confirm "Do you want to create \"Pictures\" folders (i.e. ~/Pictures/phone)"; then
    echo "Creating ~/Pictures folders (if not already existing):"
    mkdir -pv "${HOME}/Pictures/logos"
    mkdir -pv "${HOME}/Pictures/memes"
    mkdir -pv "${HOME}/Pictures/phone"
    mkdir -pv "${HOME}/Pictures/vacation"
    mkdir -pv "${HOME}/Pictures/work"
else
    echo "Will not create any \"Pictures\" folders."
fi

# create repository folders
if confirm "Do you want to create \"Programming\" folders (i.e. ~/Programming/Projects)"; then
    echo "Creating repository folders (if not already existing):"
    mkdir -pv "${HOME}/Programming/own_packages"
    mkdir -pv "${HOME}/Programming/scripts"
    mkdir -pv "${HOME}/Programming/venvs"
    mkdir -pv "${HOME}/Programming/Projects"
    mkdir -pv "${HOME}/Programming/Projects/private"
    mkdir -pv "${HOME}/Programming/Projects/work"
    mkdir -pv "${HOME}/Programming/Projects/work/customers"
    mkdir -pv "${HOME}/Programming/Projects/work/databaseDumps"
    mkdir -pv "${HOME}/Programming/Projects/work/IdeaProjects"
    mkdir -pv "${HOME}/Programming/Projects/work/s201"
    mkdir -pv "${HOME}/Programming/Projects/work/SymfonyProjects"
else
    echo "Will not create any \"Programming\" folders."
fi

echo ""

# Optionally install the global Codex templates independently.
DIR_CODEX="${CODEX_HOME:-${HOME}/.codex}"
codex_setup_available=1

if ! command -v codex >/dev/null 2>&1; then
    echo "Codex is not installed or is not available in PATH."
    codex_setup_available=0
fi

if [ ! -d "${DIR_CODEX}" ]; then
    echo "The Codex configuration directory ${DIR_CODEX} does not exist."
    codex_setup_available=0
fi

if [ "${codex_setup_available}" -eq 1 ]; then
    if confirm "Do you want to install or overwrite global Codex instructions at ${DIR_CODEX}/AGENTS.md?"; then
        if [ "$(uname -s)" = "Linux" ]; then
            codex_agents_template="LINUX_AGENTS.md.dist"
        elif [ "$(uname -s)" = "Darwin" ]; then
            codex_agents_template="MACOS_AGENTS.md.dist"
        else
            codex_agents_template=""
            echo "Unsupported operating system. Skipping global Codex instructions setup."
        fi
        if [ -n "${codex_agents_template}" ]; then
            cp "${DIR_DOTFILES}/agents_setup/${codex_agents_template}" "${DIR_CODEX}/AGENTS.md"
            echo "Installed Codex instructions at ${DIR_CODEX}/AGENTS.md"
        fi
    else
        echo "Will not install or overwrite global Codex instructions."
    fi

    if confirm "Do you want to install or overwrite the global Codex configuration at ${DIR_CODEX}/config.toml?"; then
        if ! cp "${DIR_DOTFILES}/agents_setup/config.toml.dist" "${DIR_CODEX}/config.toml"; then
            echo "Failed to install Codex configuration at ${DIR_CODEX}/config.toml" >&2
            exit 1
        fi
        echo "Installed Codex configuration at ${DIR_CODEX}/config.toml"
    else
        echo "Will not install or overwrite the global Codex configuration."
    fi
else
    echo "Skipping global Codex setup."
fi

echo ""

# Optionally link global Antigravity instructions to the global Codex AGENTS.md.
DIR_ANTIGRAVITY="${HOME}/.gemini/config"
antigravity_setup_available=1

if ! command -v agy >/dev/null 2>&1 && [ ! -d "${DIR_ANTIGRAVITY}" ]; then
    echo "Antigravity CLI (agy) is not installed and ${DIR_ANTIGRAVITY} does not exist."
    antigravity_setup_available=0
fi

if [ ! -f "${DIR_CODEX}/AGENTS.md" ]; then
    echo "Global Codex instructions at ${DIR_CODEX}/AGENTS.md do not exist."
    antigravity_setup_available=0
fi

if [ "${antigravity_setup_available}" -eq 1 ]; then
    if confirm "Do you want to symlink global Antigravity instructions at ${DIR_ANTIGRAVITY}/AGENTS.md -> ${DIR_CODEX}/AGENTS.md?"; then
        mkdir -p "${DIR_ANTIGRAVITY}"
        ln -sf "${DIR_CODEX}/AGENTS.md" "${DIR_ANTIGRAVITY}/AGENTS.md"
        echo "Linked Antigravity instructions at ${DIR_ANTIGRAVITY}/AGENTS.md -> ${DIR_CODEX}/AGENTS.md"
    else
        echo "Will not link global Antigravity instructions."
    fi
else
    echo "Skipping global Antigravity instructions setup."
fi

echo ""

# Optionally link global Claude Code instructions to the global Codex AGENTS.md.
DIR_CLAUDE="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}"
claude_setup_available=1

if ! command -v claude >/dev/null 2>&1 && [ ! -d "${DIR_CLAUDE}" ]; then
    echo "Claude Code (claude) is not installed and ${DIR_CLAUDE} does not exist."
    claude_setup_available=0
fi

if [ ! -f "${DIR_CODEX}/AGENTS.md" ]; then
    echo "Global Codex instructions at ${DIR_CODEX}/AGENTS.md do not exist."
    claude_setup_available=0
fi

if [ "${claude_setup_available}" -eq 1 ]; then
    if confirm "Do you want to symlink global Claude Code instructions at ${DIR_CLAUDE}/CLAUDE.md -> ${DIR_CODEX}/AGENTS.md?"; then
        mkdir -p "${DIR_CLAUDE}"
        ln -sf "${DIR_CODEX}/AGENTS.md" "${DIR_CLAUDE}/CLAUDE.md"
        echo "Linked Claude Code instructions at ${DIR_CLAUDE}/CLAUDE.md -> ${DIR_CODEX}/AGENTS.md"
    else
        echo "Will not link global Claude Code instructions."
    fi
else
    echo "Skipping global Claude Code instructions setup."
fi

echo -e "\nInstallation Complete!"
