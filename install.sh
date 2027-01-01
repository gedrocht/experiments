#!/usr/bin/env bash
# Install the compilers, from Ubuntu's own packages.
#
#   ./install.sh cobol            one language
#   ./install.sh fortran ada      several
#   ./install.sh all              all four
#   ./install.sh --yes cobol      don't ask before installing
#
# It shows what apt would do and asks first. It never removes packages and
# never forces anything: if apt refuses, that language is skipped.

set -uo pipefail

ROOT="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
LOG_NAME=install
# shellcheck source=lib/log.sh
source "$ROOT/lib/log.sh"

usage() {
    echo "Usage: ./install.sh [--yes] all | cobol | fortran | ada | assembly ..."
}

# Recommended extras are left out to save disk space. That is why libc6-dev,
# which the compilers need for linking, is listed here by name.
APT_OPTIONS=(--no-remove --no-install-recommends)

# Show how to run the example of the language that was just set up.
suggest_program() {
    local folder=""
    [[ $PWD == "$ROOT" ]] || folder="cd '$ROOT' && "
    echo "    Try: $folder./run.sh ${example#"$ROOT/"}"
}

install_language() {
    local language=$1 packages example
    case $language in
        cobol)    packages="gnucobol gcc libc6-dev" example=hello.cob ;;
        fortran)  packages="gfortran libc6-dev"     example=hello.f90 ;;
        ada)      packages="gnat gcc libc6-dev"     example=hello.adb ;;
        assembly) packages="nasm binutils"          example=hello.asm ;;
    esac
    example="$ROOT/$language/$example"

    # If the example already runs, there is nothing to install.
    if "$ROOT/run.sh" "$example" >/dev/null 2>&1; then
        say "$language: already installed"
        suggest_program
        return
    fi

    # Ask only for what is missing, so apt has no reason to upgrade the rest.
    local package missing=()
    for package in $packages; do
        if [[ "$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null)" != installed ]]; then
            missing+=("$package")
        fi
    done
    if ((${#missing[@]})); then
        apt_install "$language" "${missing[@]}" || return 1
    fi

    if "$ROOT/run.sh" "$example" >/dev/null; then
        say "$language: ready"
        suggest_program
    else
        fail "$language: the packages are installed, but $example did not run"
        return 1
    fi
}

apt_install() {
    local language=$1 plan answer
    shift

    if ! plan="$(LC_ALL=C apt-get install --simulate "${APT_OPTIONS[@]}" "$@" 2>&1)"; then
        fail "$language: apt refuses to install: $*"
        printf '%s\n' "$plan" | tee -a "$LOG_FILE" | sed 's/^/    /' >&2
        echo "Nothing was changed. apt's reason is above." >&2
        echo "If it can't find a package, run 'sudo apt-get update' and try again." >&2
        return 1
    fi

    echo "$language: apt would make these changes:"
    printf '%s\n' "$plan" | sed -nE \
        -e 's/^Inst ([^ ]+) \[([^]]+)\] \(([^ ]+).*/    upgrade \1 from \2 to \3/p' \
        -e 's/^Inst ([^ ]+) \(([^ ]+).*/    install \1 \2/p'

    if [[ $ASSUME_YES == no ]]; then
        if ! read -rp "Go ahead? [y/N] " answer || [[ ! $answer =~ ^[Yy]([Ee][Ss])?$ ]]; then
            echo
            fail "$language: not installed, because the changes were not confirmed"
            return 1
        fi
    fi

    log INFO "$language: installing $*"
    if ! "${SUDO[@]}" apt-get install --yes "${APT_OPTIONS[@]}" "$@" 2>&1 | tee -a "$LOG_FILE"; then
        fail "$language: apt stopped with an error. The details are above and in $LOG_FILE"
        echo "If a download failed, run 'sudo apt-get update' and try again." >&2
        return 1
    fi
}

ASSUME_YES=no
languages=()
for argument in "$@"; do
    case $argument in
        -y | --yes) ASSUME_YES=yes ;;
        -h | --help) usage; exit 0 ;;
        all) languages=(cobol fortran ada assembly) ;;
        cobol | fortran | ada | assembly) languages+=("$argument") ;;
        *) echo "error: unknown option or language: $argument" >&2; usage >&2; exit 2 ;;
    esac
done
if ((${#languages[@]} == 0)); then
    usage >&2
    exit 2
fi
if ! command -v apt-get >/dev/null; then
    fail "this script needs apt-get, so it only works on Ubuntu and Debian"
    exit 1
fi

SUDO=()
if ((EUID != 0)); then
    SUDO=(sudo)
else
    # After "sudo ./install.sh", root would own these folders, and run.sh could
    # not write to them. Give them to whoever owns this folder.
    trap 'chown -hR --reference="$ROOT" "$ROOT/logs" "$ROOT/build" 2>/dev/null' EXIT
fi

failed=()
for language in "${languages[@]}"; do
    install_language "$language" || failed+=("$language")
done
if ((${#failed[@]})); then
    fail "not ready: ${failed[*]}"
    exit 1
fi
