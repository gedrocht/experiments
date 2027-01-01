#!/usr/bin/env bash
# Compile a program and run it.
#
#   ./run.sh cobol/hello.cob              compile and run one file
#   ./run.sh fortran/temperatures         compile and run a folder of files
#   ./run.sh cobol/payroll.cob FILE ...   pass arguments to the program
#   ./run.sh --build fortran/heat.f90     compile only
#   ./run.sh cobol                        list the programs in a folder
#
# The language is chosen by the file's ending. A program made of several files
# has a folder of its own and starts in the file named main. Files named test_*
# are left out of it, and running one builds it with the folder's other files
# in place of main.
#
# Compiled programs go to build/, and logs/run.log records each compile and run.

set -uo pipefail

ROOT="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
LOG_NAME=run
# shellcheck source=lib/log.sh
source "$ROOT/lib/log.sh"

# language_of FILE: print the file's language, or nothing if it has none
language_of() {
    case $1 in
        *.cob | *.cbl) echo cobol ;;
        *.f90 | *.f95 | *.f03 | *.f08 | *.f | *.for) echo fortran ;;
        *.adb) echo ada ;;
        *.asm) echo assembly ;;
    esac
}

# main_file FOLDER: print the folder's main file, if it has one
main_file() {
    local file
    for file in "$1"/main.*; do
        if [[ -f $file && -n "$(language_of "$file")" ]]; then
            echo "$file"
            return
        fi
    done
}

# describe PROGRAM FILE: print how to run a program, and what it does. Both come
# from the comment at the top of FILE: its first line says what the program
# does, and a line with "./run.sh" shows how to run it.
describe() {
    local comment command
    comment="$(head -n 8 -- "$2" | sed -nE 's/^ *(\*>|\*|!|--|;) *//p')"
    command="$(grep -m 1 -E '^(.*\| )?\./run\.sh ' <<<"$comment")"
    echo "  ${command:-./run.sh $1}"
    [[ -z $comment ]] || echo "      ${comment%%$'\n'*}"
}

# list_programs FOLDER: fails if there are none
list_programs() {
    local entry main found=1
    for entry in "${1%/}"/*; do
        if [[ -d $entry ]]; then
            main="$(main_file "$entry")"
        elif [[ -n "$(language_of "$entry")" ]]; then
            main=$entry
        else
            continue
        fi
        if [[ -n $main ]]; then
            describe "$entry" "$main"
            found=0
        fi
    done
    return $found
}

usage() {
    echo "Usage: ./run.sh [--build] FILE-OR-FOLDER [ARGUMENTS...]"
    echo
    echo "Programs:"
    local folder
    for folder in cobol fortran ada assembly; do
        (cd "$ROOT" && list_programs "$folder")
    done
}

# need TOOL LANGUAGE: stop if the compiler is missing
need() {
    if ! command -v "$1" >/dev/null; then
        fail "$1 was not found. Install it with: $ROOT/install.sh $2"
        exit 127
    fi
}

is_free_cobol() {
    grep -qiE '^ *(>>|\$) *(SET +)?SOURCE *(FORMAT)? *(IS)? *"?FREE' -- "$1"
}

# The compiler silently drops what is past column 72 in a COBOL line.
warn_about_long_cobol_lines() {
    local file
    for file in "$@"; do
        is_free_cobol "$file" && continue
        expand -- "$file" | LC_ALL=C awk -v name="${file##*/}" '
            substr($0, 7, 1) ~ /[*\/]/ { next }
            { comment = index($0, "*>") }
            comment && comment <= 73 { next }
            substr($0, 73) ~ /[^ \r]/ {
                print "warning: " name " line " NR " goes past column 72, and COBOL ignores the rest: " substr($0, 73)
            }'
    done
}

# Runs in an empty folder and writes the finished program to ./program.
# $sources holds all files, with the one to start from first.
compile() {
    local file
    cd "$work" || return
    case $language in
        cobol)
            need cobc cobol
            warn_about_long_cobol_lines "${sources[@]}"
            # cobc translates to C first. "-A -w" hides warnings about that C code.
            if ! cobc -x -debug -A -w -I "$source_dir" -o program "${sources[@]}"; then
                is_free_cobol "${sources[0]}" ||
                    echo "hint: if the lines look right, check their layout. COBOL code goes in columns 8 to 72"
                return 1
            fi ;;
        fortran)
            need gfortran fortran
            compile_fortran ;;
        ada)
            # gnatmake finds the other files by itself.
            need gnatmake ada
            gnatmake -q -f -g -gnat2012 -gnatwa -gnata -I"$source_dir" -o program "${sources[0]}" ;;
        assembly)
            need nasm assembly
            for file in "${sources[@]}"; do
                nasm -f elf64 -g -F dwarf -I "$source_dir/" -o "${file##*/}.o" "$file" || return
            done
            ld -o program ./*.o ;;
    esac
}

# A Fortran file must be compiled after the modules that it uses. So compile
# what works, and try the rest again until all are done or none works.
compile_fortran() {
    local file messages errors waiting=("${sources[@]:1}" "${sources[0]}") failed
    while ((${#waiting[@]})); do
        failed=()
        errors=
        for file in "${waiting[@]}"; do
            if messages="$(gfortran -c -g -Wall -Wextra -fcheck=all -I "$source_dir" \
                    -o "${file##*/}.o" "$file" 2>&1)"; then
                [[ -z $messages ]] || printf '%s\n' "$messages"
            else
                failed+=("$file")
                errors+="$messages"$'\n'
            fi
        done
        if ((${#failed[@]} == ${#waiting[@]})); then
            printf '%s' "$errors"
            return 1
        fi
        waiting=("${failed[@]}")
    done
    gfortran -o program ./*.o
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

# Find the file to start from.
target=$1
shift
if [[ -d $target ]]; then
    start="$(main_file "$target")"
    if [[ -z $start ]]; then
        if programs="$(list_programs "$target")"; then
            printf 'Programs in %s:\n%s\n' "$target" "$programs" >&2
        else
            fail "no programs in the folder $target"
        fi
        exit 2
    fi
elif [[ -f $target ]]; then
    start=$target
else
    fail "no such file or folder: $target"
    for file in "$target".*; do
        if [[ -f $file && -n "$(language_of "$file")" ]]; then
            echo "Did you mean: ./run.sh $file" >&2
        fi
    done
    exit 2
fi
language="$(language_of "$start")"
if [[ -z $language ]]; then
    fail "can't tell the language of '$start' (use .cob, .cbl, .f90, .f, .adb or .asm)"
    exit 2
fi

start="$(realpath -- "$start")"
source_dir="$(dirname "$start")"
file_name="${start##*/}"
name="${file_name%.*}"
unique=$start
sources=("$start")

# In a folder with a main file, main and test_* files are built with the rest.
if [[ -n "$(main_file "$source_dir")" && $file_name == @(main.*|test_*) ]]; then
    for file in "$source_dir"/*; do
        if [[ ${file##*/} != @(main.*|test_*) && "$(language_of "$file")" == "$language" ]]; then
            sources+=("$file")
        fi
    done
    if [[ $file_name == main.* ]]; then
        unique=$source_dir
        name="${source_dir##*/}"
    fi
fi

# build/ repeats the path of the source, so programs with the same name don't
# mix. Compiling in a new folder and then moving the result into place keeps
# two runs at the same moment apart.
build="$ROOT/build/${unique#"$ROOT/"}"
program="$build/$name"
if ! mkdir -p "$build" || ! work="$(mktemp -d "$build/work.XXXXXX")"; then
    fail "cannot write to $build"
    exit 1
fi
trap 'rm -rf "$work"' EXIT

log INFO "compile $unique"
compile 2>&1 | tee -a "$LOG_FILE" >&2
status=${PIPESTATUS[0]}
if ((status == 127)); then
    exit 127    # the compiler is missing, which was already reported
elif ((status != 0)); then
    fail "$name did not compile (exit code $status)"
    exit "$status"
fi
mv -fT "$work/program" "$program" || exit 1
rm -rf "$work"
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
