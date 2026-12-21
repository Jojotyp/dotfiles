#!/usr/bin/env bash
############################
# This script provides PATH variables for .bashrc

# to prepend to PATH
## PATH="$[VAR]/[REST_PATH]:$PATH"

# to append to PATH
## PATH="$PATH:$[VAR]/[REST_PATH]
############################

# Add PATH entries idempotently so re-sourcing the shell configuration does
# not prepend or append the same directory again.
_dotfiles_path_contains() {
    case ":${PATH-}:" in
        *":${1}:"*) return 0 ;;
        *) return 1 ;;
    esac
}

_dotfiles_path_remove() {
    [ -n "${1-}" ] || return 0
    _dotfiles_new_path=""
    _dotfiles_remaining="${PATH-}"
    while [ -n "$_dotfiles_remaining" ]; do
        case "$_dotfiles_remaining" in
            *:*)
                _dotfiles_entry="${_dotfiles_remaining%%:*}"
                _dotfiles_remaining="${_dotfiles_remaining#*:}"
                ;;
            *)
                _dotfiles_entry="$_dotfiles_remaining"
                _dotfiles_remaining=""
                ;;
        esac
        if [ -n "$_dotfiles_entry" ] && [ "$_dotfiles_entry" != "$1" ]; then
            _dotfiles_new_path="${_dotfiles_new_path:+${_dotfiles_new_path}:}${_dotfiles_entry}"
        fi
    done
    PATH="$_dotfiles_new_path"
    unset _dotfiles_new_path _dotfiles_remaining _dotfiles_entry
    export PATH
}

_dotfiles_path_prepend() {
    [ -n "${1-}" ] || return 0
    _dotfiles_path_contains "$1" || PATH="$1${PATH:+:$PATH}"
    export PATH
}

_dotfiles_path_prioritize() {
    [ -n "${1-}" ] || return 0
    _dotfiles_path_remove "$1"
    PATH="$1${PATH:+:$PATH}"
    export PATH
}

_dotfiles_path_append() {
    [ -n "${1-}" ] || return 0
    _dotfiles_path_contains "$1" || PATH="${PATH:+$PATH:}$1"
    export PATH
}

_dotfiles_path_deduplicate() {
    PATH=$(printf '%s' "${PATH-}" | awk -v RS=: '
        !seen[$0]++ {
            if (unique_count > 0) {
                printf ":"
            }
            printf "%s", $0
            unique_count++
        }
    ')
    export PATH
}

# Set Flatpak application paths to show them in desktop environment
if [ -z "${XDG_DATA_DIRS-}" ]; then
    XDG_DATA_DIRS="/usr/local/share:/usr/share"
fi
XDG_DATA_DIRS="/var/lib/flatpak/exports/share:${XDG_DATA_DIRS}"
XDG_DATA_DIRS="${HOME}/.local/share/flatpak/exports/share:${XDG_DATA_DIRS}"
export XDG_DATA_DIRS


# PATH & OTHER VARIABLES #
# include system binaries for user if missing (preserve existing order)
if [ -d "/sbin" ]; then
    _dotfiles_path_append "/sbin"
fi

# include system binaries for user if missing (preserve existing order)
if [ -d "/usr/sbin" ]; then
    _dotfiles_path_append "/usr/sbin"
fi

# include system binaries for user
if [ -d "/usr/local/lib" ]; then
    _dotfiles_path_prepend "/usr/local/lib"
fi

# Individual programs, binaries or configs
## Android Studio
if [ -d "/opt/android-studio/bin" ]; then
    _dotfiles_path_prepend "/opt/android-studio/bin"
fi

## Android platform-tools
# Android SDK (Linux: ~/Android/Sdk, macOS: ~/Library/Android/sdk)
_android_sdk=""
for d in "$HOME/Android/Sdk" "$HOME/Library/Android/sdk"; do
  if [ -d "$d" ]; then
    _android_sdk="$d"
    break
  fi
done

if [ -n "$_android_sdk" ]; then
  export ANDROID_HOME="$_android_sdk"
  export ANDROID_SDK_ROOT="$_android_sdk"

  # Add to PATH only if the directory exists
  [ -d "$ANDROID_HOME/platform-tools" ] && _dotfiles_path_append "$ANDROID_HOME/platform-tools"
  [ -d "$ANDROID_HOME/emulator" ] && _dotfiles_path_append "$ANDROID_HOME/emulator"

  # cmdline-tools: prefer latest, but also accept a versioned folder
  if [ -d "$ANDROID_HOME/cmdline-tools/latest/bin" ]; then
    _dotfiles_path_append "$ANDROID_HOME/cmdline-tools/latest/bin"
  else
    # pick first versioned cmdline-tools directory if present
    for v in "$ANDROID_HOME/cmdline-tools"/*/bin; do
      [ -d "$v" ] && _dotfiles_path_append "$v" && break
    done
  fi
fi

unset _android_sdk


# ## Android platform-tools
# if [ -d "/usr/lib/android-sdk/cmdline-tools" ] && [ -d "/usr/lib/android-sdk/platform-tools" ]; then
#     export ANDROID_HOME="/usr/lib/android-sdk"
#     export PATH="$PATH:$ANDROID_HOME/cmdline-tools/bin"
#     export PATH="$PATH:$ANDROID_HOME/platform-tools"
# fi

## Antigravity CLI
# Prevent German 'ß' from being translated to Alt+s (Option+s on US macOS layout)
export AGY_CLI_MAC_OPTION_AS_ALT=0

## Homebrew (macOS)
if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

## Cargo (Rust)
if [ -f "$HOME/.cargo/env" ]; then 
    . "$HOME/.cargo/env"
fi

## Google Chrome / Microsoft Edge (Linux + macOS)
# --- Linux (your Flatpak wrapper) ---
if [ -x "/usr/local/bin/google-chrome-flatpak" ]; then
  export CHROME_PATH="/usr/local/bin/google-chrome-flatpak"
  export EDGE_PATH="/usr/local/bin/google-chrome-flatpak"
fi

# --- macOS ---
# Prefer Chrome, fall back to Edge if you want
if [ -z "${CHROME_PATH:-}" ]; then
  if [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]; then
    export CHROME_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  elif [ -x "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]; then
    export CHROME_PATH="$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  fi
fi

if [ -z "${EDGE_PATH:-}" ]; then
  if [ -x "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" ]; then
    export EDGE_PATH="/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
  elif [ -x "$HOME/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" ]; then
    export EDGE_PATH="$HOME/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
  fi
fi

# Optional: provide `google-chrome` command on macOS (handy for scripts)
# (Symlink is cleaner, but alias works without admin rights)
if [ -n "${CHROME_PATH:-}" ]; then
  alias google-chrome="\"$CHROME_PATH\""
fi


## IntelliJ IDEA
if [ -d "$HOME/.local/share/applications" ]; then
    _dotfiles_path_prepend "$HOME/.local/share/applications"
fi

## Imagick
if [ -d "/opt/ImageMagick" ]; then
    export MAGICK_HOME="/opt/ImageMagick"
    _dotfiles_path_prepend "$MAGICK_HOME/bin"
    LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$MAGICK_HOME/lib"
    export LD_LIBRARY_PATH
fi

## JDK (Java) - Linux + macOS
# Prefer JDK 17 if available (Android/Gradle friendly)
if command -v /usr/libexec/java_home >/dev/null 2>&1; then
  # macOS (Temurin installs into /Library/Java/JavaVirtualMachines)
  _JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null || /usr/libexec/java_home 2>/dev/null)"
  if [ -n "$_JAVA_HOME" ] && [ -d "$_JAVA_HOME" ]; then
    export JAVA_HOME="$_JAVA_HOME"
    _dotfiles_path_prepend "$JAVA_HOME/bin"
  fi
  unset _JAVA_HOME

elif [ -d "/usr/lib/jvm" ]; then
  # Linux (common layouts)
  if command -v readlink >/dev/null 2>&1 && [ -x /usr/bin/java ]; then
    _JAVA_BIN="$(readlink -f /usr/bin/java 2>/dev/null)"
    if [ -n "$_JAVA_BIN" ]; then
      export JAVA_HOME="$(dirname "$(dirname "$_JAVA_BIN")")"
      _dotfiles_path_prepend "$JAVA_HOME/bin"
    fi
    unset _JAVA_BIN
  fi
fi

# Fall back to Android Studio's bundled JDK on Linux without a system Java.
if [ -z "${JAVA_HOME:-}" ] && ! command -v java >/dev/null 2>&1 && [ -x /opt/android-studio/jbr/bin/java ]; then
  export JAVA_HOME="/opt/android-studio/jbr"
  _dotfiles_path_prepend "$JAVA_HOME/bin"
fi


## nvm
## nvm (Linux + macOS/Homebrew)
export NVM_DIR="$HOME/.nvm"
[ -d "$NVM_DIR" ] || mkdir -p "$NVM_DIR"

# 1) Prefer "classic" install (common on Linux): ~/.nvm/nvm.sh
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"

# 2) Fallback: Homebrew install (common on macOS)
elif command -v brew >/dev/null 2>&1; then
  _NVM_BREW_PREFIX="$(brew --prefix nvm 2>/dev/null)"

  if [ -n "$_NVM_BREW_PREFIX" ] && [ -s "$_NVM_BREW_PREFIX/nvm.sh" ]; then
    . "$_NVM_BREW_PREFIX/nvm.sh"

    # optional completion (works fine in zsh)
    [ -s "$_NVM_BREW_PREFIX/etc/bash_completion.d/nvm" ] && . "$_NVM_BREW_PREFIX/etc/bash_completion.d/nvm"
  fi

  unset _NVM_BREW_PREFIX
fi

# nvm's default alias can point to a newer release than is installed locally.
# In that case nvm is loaded, but node and npm are not added to PATH. Prefer the
# configured default and fall back to the newest installed Node version.
if command -v nvm >/dev/null 2>&1 && ! command -v node >/dev/null 2>&1; then
  nvm use default --silent >/dev/null 2>&1 || nvm use node --silent >/dev/null 2>&1
fi

## OpenSSL
export OPENSSL_ROOT_DIR="/usr/"

## PhpStorm
if [ -d "/opt/PhpStorm" ]; then
    _dotfiles_path_prepend "/opt/PhpStorm/bin"
fi

## Toolbox
if [ -d "$HOME/.local/share/JetBrains/Toolbox/scripts" ]; then
    _dotfiles_path_prepend "$HOME/.local/share/JetBrains/Toolbox/scripts"
fi

# Ensure user's private bin directories always take precedence over system
# paths (even if the OS/session already added them later in PATH).
if [ -d "$HOME/bin" ]; then
    _dotfiles_path_prioritize "$HOME/bin"
fi

if [ -d "$HOME/.local/bin" ]; then
    _dotfiles_path_prioritize "$HOME/.local/bin"
fi

# Tools sourced above (for example Homebrew, Cargo or nvm) may also update PATH.
# Keep the first occurrence of every entry and remove any duplicates they left.
_dotfiles_path_deduplicate
unset -f _dotfiles_path_contains _dotfiles_path_remove _dotfiles_path_prepend _dotfiles_path_prioritize _dotfiles_path_append _dotfiles_path_deduplicate
