#!/usr/bin/env bash
############################
# This script provides utility functions for other scripts
############################

# Usage: confirm [--default-yes] "Question"
confirm() {
    local choices="y/N" default_answer=n response
    if [[ "${1:-}" == "--default-yes" ]]; then
        choices="Y/n"
        default_answer=y
        shift
    fi

    while read -r -p "${1:-Are you sure?} [$choices] " response; do
        case "${response:-$default_answer}" in
            y|yes|YES) return 0 ;;
            n|no|NO) return 1 ;;
            *) echo "Please enter y, n, yes, no, YES or NO." >&2 ;;
        esac
    done
    return 1
}
