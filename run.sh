#!/usr/bin/env bash
# Compile a program and run it.
#
#   ./run.sh cobol/hello.cob              compile and run
#   ./run.sh cobol/payroll.cob FILE ...   pass arguments to the program
#   ./run.sh --build fortran/heat.f90     compile only
#
# The language is chosen by the file's ending. Compiled programs go to build/,
# and logs/run.log records each compile and run.

set -uo pipefail

ROOT="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
LOG_NAME=run
# shellcheck source=lib/log.sh
source "$ROOT/lib/log.sh"

usage() {
    echo "Usage: ./run.sh [--build] FILE [ARGUMENTS...]"
    echo
    echo "Examples:"
    (cd "$ROOT" && printf '  ./run.sh %s\n' cobol/*.cob fortran/*.f90 ada/*.adb assembly/*.asm)
}

# need TOOL LANGUAGE: stop if the compiler is missing
need() {
    if ! command -v "$1" >/dev/null; then
        fail "$1 was not found. Install it with: $ROOT/install.sh $2"
        exit 127
    fi
}

compile() {
    case $language in
        cobol)
            need cobc cobol
            # cobc translates to C first. "-A -w" hides warnings about that C code.
            cobc -x -debug -A -w -I "$source_dir" -o "$program" "$source" ;;
        fortran)
            need gfortran fortran
            gfortran -g -Wall -Wextra -fcheck=all -J "$build" -o "$program" "$source" ;;
        ada)
            need gnatmake ada
            # gnatmake leaves its binder files in the current folder.
            cd "$build" &&
                gnatmake -q -f -g -gnat2012 -gnatwa -gnata -D "$build" -o "$program" "$source" ;;
        assembly)
            need nasm assembly
            nasm -f elf64 -g -F dwarf -I "$source_dir/" -o "$program.o" "$source" &&
                ld -o "$program" "$program.o" ;;
    esac
}

build_only=no
case ${1-} in
    --build) build_only=yes; shift ;;
    -h | --help) usage; exit 0 ;;
esac
if (($# == 0)); then
    usage >&2
    exit 2
fi

source=$1
shift
case $source in
    *.cob | *.cbl) language=cobol ;;
    *.f90 | *.f95 | *.f03 | *.f08 | *.f | *.for) language=fortran ;;
    *.adb) language=ada ;;
    *.asm) language=assembly ;;
    *)
        fail "can't tell the language of '$source' (use .cob, .cbl, .f90, .f, .adb or .asm)"
        exit 2 ;;
esac
if [[ ! -f $source ]]; then
    fail "no such file: $source"
    exit 2
fi

source="$(realpath -- "$source")"
source_dir="$(dirname "$source")"
name="$(basename "${source%.*}")"
build="$ROOT/build/$language/$name"
program="$build/$name"

mkdir -p "$build" || exit 1
rm -f "$program"
log INFO "compile $source"
compile 2>&1 | tee -a "$LOG_FILE" >&2
status=${PIPESTATUS[0]}
if ((status == 127)); then
    exit 127    # the compiler is missing, which was already reported
elif ((status != 0)); then
    fail "$name did not compile (exit code $status)"
    exit "$status"
fi
if [[ $build_only == yes ]]; then
    say "built $program"
    exit 0
fi

# Ctrl+C stops the program, and this script still logs how it ended.
trap : INT
log INFO "run $name"
started=$SECONDS
"$program" "$@"
status=$?
log INFO "$name ended with exit code $status after $((SECONDS - started)) s"
# 128 + a signal's number means that signal, but a program can also return such
# a number itself. Numbers that fit no signal are reported as exit codes.
if ((status > 128)) && signal="$(kill -l "$status" 2>/dev/null)"; then
    fail "$name was stopped by signal $signal"
elif ((status != 0)); then
    echo "$name ended with exit code $status" >&2
fi
exit "$status"
