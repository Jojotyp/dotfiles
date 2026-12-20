# .bash_aliases
### COMMAND CONFIGURATIONS ###

# TERMINAL OUTPUT #
# cat newline to prevent mash into next prompt
cat_with_newline() {
    command cat "$@"
    echo
}

alias cat="cat_with_newline"


# xclip
## copy command output to  clipboard (usage: $COMMAND | clip)
# Check if we are on macOS by looking for the OS uname
clip_output() {
    if command -v pbcopy >/dev/null 2>&1; then
        pbcopy
    elif command -v xclip >/dev/null 2>&1; then
        xclip -selection clipboard
    else
        echo "No clipboard tool found (pbcopy/xclip)." >&2
        return 1
    fi
}

# clipboard (macOS)
alias clip="clip_output"


copy_last_command() {
    local last_line
    
    if [ -n "$ZSH_VERSION" ]; then
        # Zsh: -1 is the current command, so we need -2
        last_line=$(fc -ln -2 -2 2>/dev/null)
    else
        # Bash: -1 is the previous command
        last_line=$(fc -ln -1 2>/dev/null)
    fi

    # Exit if nothing was found
    [ -z "$last_line" ] && return 1

    # Normalize whitespace
    trimmed=$(printf '%s\n' "$last_line" | awk '{$1=$1}1')

    # macOS uses 'pbcopy', Linux usually 'xclip'
    # This check ensures 'clip' works on both
    if command -v pbcopy >/dev/null 2>&1; then
        printf '%s' "$trimmed" | pbcopy
    else
        printf '%s' "$trimmed" | eval clip
    fi

    printf 'Copied:\n%s\n' \""$trimmed"\"
}

alias cplc="copy_last_command"


# usage:
# 1) recall a previous command with ↑, edit it to start with: cpfc <the command you want to copy>
# 2) press Enter --> the text after "cpfc " is copied to clipboard
# Also: you can call `cpfc some text here` and it will copy the arguments directly.
copy_following_command() {
    # If user supplied args when calling cpfc, copy those (simple mode)
    if [ "$#" -gt 0 ]; then
        printf '%s\n' "$*" | eval clip
        printf 'Copied:\n%s\n' \""$*"\"
    fi
}

alias cpfc="copy_following_command"


curl_with_newline() {
    command curl "$@"
    echo
}

alias curl="curl_with_newline"


# npm
_toggle_npm_min_release_age() {
    local npmrc="${HOME}/.npmrc"
    local toggle_status
    local tmp

    if [ ! -f "$npmrc" ]; then
        printf 'toggle_npm_min_release_age: %s does not exist\n' "$npmrc" >&2
        return 1
    fi

    tmp=$(mktemp "${TMPDIR:-/tmp}/toggle_npm_min_release_age.XXXXXX") || return 1

    if grep -Eq '^[[:space:]]*min-release-age[[:space:]]*=' "$npmrc"; then
        if ! sed -E 's/^([[:space:]]*)(min-release-age[[:space:]]*=)/\1# \2/' "$npmrc" > "$tmp"; then
            command rm -f "$tmp"
            return 1
        fi
        toggle_status="Disabled"
    elif grep -Eq '^[[:space:]]*[#;][[:space:]]*min-release-age[[:space:]]*=' "$npmrc"; then
        if ! sed -E 's/^([[:space:]]*)[#;][[:space:]]*(min-release-age[[:space:]]*=)/\1\2/' "$npmrc" > "$tmp"; then
            command rm -f "$tmp"
            return 1
        fi
        toggle_status="Enabled"
    else
        command rm -f "$tmp"
        printf 'toggle_npm_min_release_age: min-release-age was not found in %s\n' "$npmrc" >&2
        return 1
    fi

    if ! command cat "$tmp" > "$npmrc"; then
        command rm -f "$tmp"
        return 1
    fi
    command rm -f "$tmp"
    printf '%s min-release-age in %s\n' "$toggle_status" "$npmrc"
}

alias toggle_npm_min_release_age="_toggle_npm_min_release_age"


# Codex
# Toggle the custom notification hook that plays the task-completion sound.
# The hook is configured in the user-level Codex config because Codex ignores
# `notify` in project-local config files. Usage: toggle_codex_completion_sound
_toggle_codex_completion_sound() {
    local codex_home="${CODEX_HOME:-${HOME}/.codex}"
    local config="${codex_home}/config.toml"
    local active_pattern='^[[:space:]]*notify[[:space:]]*=[[:space:]]*\[[[:space:]]*"[^"]*/own_settings/play-completion-sound\.sh"[[:space:]]*\][[:space:]]*$'
    local disabled_pattern='^[[:space:]]*#[[:space:]]*notify[[:space:]]*=[[:space:]]*\[[[:space:]]*"[^"]*/own_settings/play-completion-sound\.sh"[[:space:]]*\][[:space:]]*$'
    local active_count disabled_count mode status tmp

    if [ ! -f "$config" ]; then
        printf 'toggle_codex_completion_sound: %s does not exist\n' "$config" >&2
        return 1
    fi

    # Replacing a symlink atomically would replace the link itself, so refuse
    # it instead of unexpectedly changing how the config is managed.
    if [ -L "$config" ]; then
        printf 'toggle_codex_completion_sound: refusing to replace symlink: %s\n' "$config" >&2
        return 1
    fi

    active_count=$(grep -Ec "$active_pattern" "$config" || true)
    disabled_count=$(grep -Ec "$disabled_pattern" "$config" || true)

    if [ "$active_count" -eq 1 ] && [ "$disabled_count" -eq 0 ]; then
        mode="disable"
        status="Disabled"
    elif [ "$active_count" -eq 0 ] && [ "$disabled_count" -eq 1 ]; then
        mode="enable"
        status="Enabled"
    else
        printf 'toggle_codex_completion_sound: expected exactly one active or commented completion-sound hook in %s\n' "$config" >&2
        return 1
    fi

    # Create the replacement beside config.toml so the final rename is atomic.
    # mktemp also gives the new config restrictive permissions (0600).
    tmp=$(mktemp "${config}.toggle_codex_completion_sound.XXXXXX") || return 1

    if ! awk \
        -v mode="$mode" \
        -v active_pattern="$active_pattern" \
        -v disabled_pattern="$disabled_pattern" '
        {
            if (mode == "disable" && $0 ~ active_pattern) {
                indent = $0
                sub(/[^[:space:]].*$/, "", indent)
                line = $0
                sub(/^[[:space:]]*/, "", line)
                print indent "# " line
                next
            }

            if (mode == "enable" && $0 ~ disabled_pattern) {
                indent = $0
                sub(/[^[:space:]].*$/, "", indent)
                line = $0
                sub(/^[[:space:]]*#[[:space:]]*/, "", line)
                print indent line
                next
            }

            print
        }
    ' "$config" > "$tmp"; then
        command rm -f "$tmp"
        return 1
    fi

    if ! command mv "$tmp" "$config"; then
        command rm -f "$tmp"
        return 1
    fi

    printf '%s Codex completion sound hook in %s\n' "$status" "$config"
}

alias toggle_codex_completion_sound="_toggle_codex_completion_sound"


# go to /home/fabi/Programming/Projects/private/<project> (or to a named project if you pass an argument)
go_to_proj_root() {
  local project="$1"
  if [[ -n $project ]]; then
    cd "/home/fabi/Programming/Projects/private/$project" 2>/dev/null || { echo "No such project: $project"; return 1; }
    return
  fi

  local cur dest
  cur="$(pwd)"
  dest="$(printf '%s' "$cur" | sed -n 's#^\(/home/fabi/Programming/Projects/private/[^/]*\).*#\1#p')"

  if [[ -n $dest ]]; then
    cd "$dest" || return
  else
    echo "Not inside /home/fabi/Programming/Projects/private/<project> (pwd: $cur)"
    return 1
  fi
}

alias proj_root="go_to_proj_root"


# go to /var/www/Projects/<project> (or to a named project if you pass an argument)
go_to_projv_root() {
  local project="$1"
  if [[ -n $project ]]; then
    cd "/var/www/Projects/$project" 2>/dev/null || { echo "No such project: $project"; return 1; }
    return
  fi

  local cur dest
  cur="$(pwd)"
  dest="$(printf '%s' "$cur" | sed -n 's#^\(/var/www/Projects/[^/]*\).*#\1#p')"

  if [[ -n $dest ]]; then
    cd "$dest" || return
  else
    echo "Not inside /var/www/Projects/<project> (pwd: $cur)"
    return 1
  fi
}

alias projv_root="go_to_projv_root" # for listing in 'alias'


# go to .../(IdeaProjects|PhpStormProjects|SymfonyProjects)/<project>
go_to_work_proj_root_symfony() {
  local cur prefix rest project dest
  cur="$(pwd)"

  local roots=("IdeaProjects" "PhpStormProjects" "SymfonyProjects")
  local root
  for root in "${roots[@]}"; do
    prefix="${cur%%/$root/*}"
    if [[ "$prefix" != "$cur" ]]; then
      rest="${cur#"$prefix/$root/"}"
      project="${rest%%/*}"
      if [[ -n "$project" ]]; then
        if [[ -n "$prefix" ]]; then
          dest="$prefix/$root/$project"
        else
          dest="/$root/$project"
        fi
        cd "$dest" || return
        return
      fi
    fi
  done

  echo "None of IdeaProjects, PhpStormProjects, SymfonyProjects found in path: $cur"
  return 1
}

alias work_proj_root_symfony="go_to_work_proj_root_symfony"


# file backup
# create incremental backup next to the original file
backup() {
  # Usage: bak [--no-increment] FILE [FILE ...]  or  bak [--no-increment]  # paste paths, then Ctrl-D
  if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    printf 'Usage: bak [--no-increment] FILE [FILE ...]\n'
    printf '   or: bak [--no-increment]    # paste newline-delimited paths, then press Ctrl-D\n'
    printf 'Note: for a multiline command, put \\ at the end of each continued line.\n'
    printf '\n'
    printf 'Options:\n'
    printf '  --no-increment  skip files whose .bak already exists instead of creating FILE1.bak\n'
    return 0
  fi

  local src candidate n exit_status=0 no_increment=0
  local -a sources=()

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --no-increment)
        no_increment=1
        ;;
      --)
        shift
        sources+=("$@")
        break
        ;;
      -*)
        printf 'bak: unknown option: %s\n' "$1" >&2
        printf 'Usage: bak [--no-increment] FILE [FILE ...]\n' >&2
        return 2
        ;;
      *)
        sources+=("$1")
        ;;
    esac
    shift
  done

  if [ "${#sources[@]}" -lt 1 ]; then
    if [ -t 0 ]; then
      printf 'Paste newline-delimited paths, then press Ctrl-D.\n' >&2
    fi

    while IFS= read -r src || [ -n "$src" ]; do
      src="${src#"${src%%[![:space:]]*}"}"
      src="${src%"${src##*[![:space:]]}"}"
      if [ -n "$src" ]; then
        sources+=("$src")
      fi
    done

    if [ "${#sources[@]}" -lt 1 ]; then
      printf 'Usage: bak [--no-increment] FILE [FILE ...]\n'
      printf '   or: bak [--no-increment]    # paste newline-delimited paths, then press Ctrl-D\n'
      printf 'Note: for a multiline command, put \\ at the end of each continued line.\n'
      return 2
    fi
  fi

  for src in "${sources[@]}"; do
    # existence & type checks
    if [ ! -e "$src" ]; then
      printf 'bak: source not found: %s\n' "$src" >&2
      exit_status=1
      continue
    fi
    if [ -d "$src" ]; then
      printf 'bak: source is a directory (not supported): %s\n' "$src" >&2
      exit_status=1
      continue
    fi

    # first candidate: original + .bak
    candidate="${src}.bak"

    # if free, copy and continue
    if [ ! -e "$candidate" ]; then
      if cp -a -- "$src" "$candidate"; then
        printf 'Backup created: %s\n' "$candidate"
      else
        exit_status=1
      fi
      continue
    fi

    if [ "$no_increment" -eq 1 ]; then
      printf 'bak: backup already exists, skipping: %s\n' "$candidate" >&2
      continue
    fi

    # otherwise find next available numbered backup: file1.bak, file2.bak ...
    n=1
    while : ; do
      candidate="${src}${n}.bak"
      if [ ! -e "$candidate" ]; then
        if cp -a -- "$src" "$candidate"; then
          printf 'Backup created: %s\n' "$candidate"
        else
          exit_status=1
        fi
        break
      fi
      n=$((n + 1))
      # safety cap to avoid infinite loop
      if [ "$n" -gt 10000 ]; then
        printf 'bak: failed to find free backup name after 10000 attempts: %s\n' "$src" >&2
        exit_status=3
        break
      fi
    done
  done

  return "$exit_status"
}

alias bak="backup" # for listing in 'alias'
#####


# file and dir listing
# colorize by LS_COLORS in dotfiles/load/shared_prompt.sh
OS=$(uname)
if [ "$OS" = "Darwin" ]; then
    if command -v gls >/dev/null 2>&1; then
        alias ls="gls --color=auto -v"
    else
        alias ls="ls -G"
    fi
else
    alias ls="ls --color=auto -v" # colored; sorted: dotfiles -> normal files
fi
# alias ls="ls --color=auto" # colorize by LS_COLORS in dotfiles/load/shared_prompt.sh
alias l="ls -CF"
alias la="ls -a"
alias ll="ls -alF"
if [ "$OS" = "Darwin" ]; then
    alias llsize="ls -alF -S"
    alias lldate="ls -alF -t"
else
    alias llsize="ls -alF --sort=size"
    alias lldate="ls -alF --sort=time"
fi

# long listing, alphabetical with directories first; macOS needs "coreutils" package
llalpha() {
    if command -v gls >/dev/null 2>&1; then
        gls -alF --color=auto --group-directories-first --sort=name "$@"
        return
    fi
    if ls --group-directories-first >/dev/null 2>&1; then
        command ls -alF --color=auto --group-directories-first --sort=name "$@"
        return
    fi

    # BSD fallback: approximate alpha sort by name; directories first.
    local total
    total=$(command ls -alFG "$@" 2>/dev/null | sed -n '1p')
    [ -n "$total" ] && printf '%s\n' "$total"
    command ls -alFG -d "$@"*/ 2>/dev/null | sed '1d' | sort -f -k9,9
    command ls -alFG -p "$@" 2>/dev/null | sed '1d' | awk '$NF !~ /\/$/' | sort -f -k9,9
}

alias lls="llalpha"


# history grep of commands
## show commands entered before from .bash_history (usage: hgrep COMMAND)
alias hgrep="history | grep"


# DIRs #
## move up dirs
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."
alias ......="cd ../../../../.."
alias .......="cd ../../../../../.."
alias ........="cd ../../../../../../.."
alias .........="cd ../../../../../../../.."
alias ..........="cd ../../../../../../../../.."
alias ...........="cd ../../../../../../../../../.."

# common dirs
## general
alias Documents="cd $HOME/Documents"
alias Downloads="cd $HOME/Downloads"
alias Music="cd $HOME/Music"
alias Pictures="cd $HOME/Pictures"
alias Programming="cd $HOME/Programming"
alias Screenshots="cd $HOME/Screenshots"
alias Videos="cd $HOME/Videos"

## setup
alias dotfiles="cd $HOME/dotfiles"
alias hints="cd $HOME/Programming/hints"

alias me="cd $HOME/Documents/me"

alias own_packages="cd $HOME/Programming/own_packages"

## Programming: private
alias private="cd $HOME/Programming/Projects/private"
alias progr="cd $HOME/Programming"
alias proj="cd $HOME/Programming/Projects"
alias projv="cd /var/www/Projects"
alias scripts="cd $HOME/Programming/scripts"
alias skills="cd $HOME/Programming/Projects/private/skills"
alias venvs="cd $HOME/Programming/venvs"

## Programming: work
alias customers="cd $HOME/Programming/Projects/work/customers"
alias work="cd $HOME/Programming/Projects/work"
alias work_idea="cd $HOME/Programming/Projects/work/IdeaProjects"
alias work_ub="cd ./vendor/studio201/user-backend-bundle/src/Studio201/UserBackendBundle" # only from project root
alias work_php="cd $HOME/Programming/Projects/work/PhpStormProjects"

# GIT SSH key prompt session store PW
alias git_ssh='eval "$(ssh-agent -s)" && ssh-add ~/.ssh/id_ed25519'


# SOURCING #
## ~/.bashrc
alias s_brc="source ~/.bashrc"
alias s_zrc="source ~/.zshrc"

## Python venv activate
alias s_lv="source lvenv/bin/activate"
alias s_v="source venv/bin/activate"
alias s_cv="source bin/activate" # activate in a current venv


# OTHERS #
# PHP
## Homebrew PHP versions
if command -v brew >/dev/null 2>&1; then
    for _php_alias_entry in \
        "7.3:php@7.3" \
        "7.4:php@7.4" \
        "8.2:php@8.2" \
        "8.3:php@8.3" \
        "8.4:php@8.4" \
        "8.5:php"; do
        _php_alias_name="${_php_alias_entry%%:*}"
        _php_formula="${_php_alias_entry#*:}"

        if _php_prefix="$(brew --prefix "$_php_formula" 2>/dev/null)" \
            && [ -x "$_php_prefix/bin/php" ]; then
            alias "php${_php_alias_name}=$_php_prefix/bin/php"
        fi
    done
    unset _php_alias_entry _php_alias_name _php_formula _php_prefix
fi

## Import Mapping messenger
alias im_messenger="php bin/console messenger:consume async -vv"
alias php_cc="php -d memory_limit=-1 bin/console cache:clear"

# Python
alias py3="python3"
alias py3.12="python3.12"
alias python="python3"

# sync most recent screenshots and camera photos from currently connected Android phone to ~/Screenshots/<PHONE>/
alias syncc="~/Programming/scripts/phone_sync/sync_camera.sh" # most recent photos and videos
alias syncs="~/Programming/scripts/phone_sync/sync_screenshots.sh"
alias syncr="~/Programming/scripts/phone_sync/sync_recent.sh" # most recent ALL media (DCIM, Pictures, WhatsApp Images)
alias syncp="~/Programming/scripts/phone_sync/sync_media.sh" # backup for ALL media
# sync Samsung Notes
alias syncn="~/Programming/scripts/phone_sync/sync_notes.sh" # backup for notes

# fastfetch (replacement for neofetch)
if command -v fastfetch >/dev/null 2>&1; then
    alias neofetch="fastfetch"
fi

# upgradable
if command -v apt >/dev/null 2>&1; then
    alias uga="apt list --upgradable"
    alias upgradable="apt list --upgradable"
elif command -v brew >/dev/null 2>&1; then
    alias uga="brew outdated"
    alias upgradable="brew outdated"
fi


# root #
if [ "$(whoami)" = "root" ]; then
    alias rm="rm -i"
    alias cp="cp -i"
    alias mv="mv -i"
fi
