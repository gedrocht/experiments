#!/usr/bin/env bash
# Run the tests. It installs nothing and needs nothing beyond the compilers.
#
#   ./test.sh                     all tests
#   ./test.sh cobol install       only these groups (a group is a file in tests/)
#
# Each test is a function named test_* and works in a fresh copy of this folder,
# so it can change anything. Tests are skipped if their compiler is missing.
# The install tests use a stand-in for apt and never touch the real one.

set -uo pipefail

ROOT="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
SKIPPED=77

# run COMMAND...: keep its exit code in $status, and what it prints in $output
# and $errors. Input comes from the caller, as in: run ./program <<<"text"
run() {
    "$@" >"$SCRATCH/output" 2>"$SCRATCH/errors"
    status=$?
    output="$(tr -d '\0' <"$SCRATCH/output")"
    errors="$(tr -d '\0' <"$SCRATCH/errors")"
}

# The expect_ functions end the test at the first thing that is wrong.
give_up() {
    printf '%s\n' "$@"
    exit 1
}

expect_status() {
    [[ $status == "$1" ]] || give_up "expected exit code $1, got $status" \
        "--- output:" "$output" "--- errors:" "$errors"
}

# expect_same EXPECTED ACTUAL
expect_same() {
    [[ $2 == "$1" ]] || give_up "expected:" "$1" "got:" "$2"
}

# expect_has TEXT PART
expect_has() {
    [[ $1 == *"$2"* ]] || give_up "expected to find: $2" "in:" "$1"
}

expect_lacks() {
    [[ $1 != *"$2"* ]] || give_up "expected not to find: $2" "in:" "$1"
}

# need TOOL...: skip the test if a compiler is missing
need() {
    local tool
    for tool in "$@"; do
        if ! command -v "$tool" >/dev/null; then
            echo "$tool is not installed"
            exit "$SKIPPED"
        fi
    done
}

groups=("$@")
if ((${#groups[@]} == 0)); then
    for file in "$ROOT"/tests/*.sh; do
        file="${file##*/}"
        groups+=("${file%.sh}")
    done
fi
for group in "${groups[@]}"; do
    if [[ ! -f $ROOT/tests/$group.sh ]]; then
        echo "error: no such group of tests: $group" >&2
        echo "Groups: $(cd "$ROOT/tests" && ls | sed 's/\.sh$//' | paste -sd ' ')" >&2
        exit 2
    fi
done

WORK="$(mktemp -d)" || exit 1
trap 'rm -rf "$WORK"' EXIT

passed=0 failed=0 skipped=0
for group in "${groups[@]}"; do
    echo "$group"
    tests="$(source "$ROOT/tests/$group.sh" && compgen -A function test_)"
    if [[ -z $tests ]]; then
        echo "  FAILED   no tests could be read from tests/$group.sh"
        failed=$((failed + 1))
    fi
    for test in $tests; do
        SCRATCH="$WORK/$group.$test"
        KIT="$SCRATCH/kit"
        mkdir -p "$KIT"
        cp -r "$ROOT"/{lib,cobol,fortran,ada,assembly,install.sh,run.sh} "$KIT"
        message="$(source "$ROOT/tests/$group.sh" && cd "$KIT" && "$test" 2>&1 </dev/null)"
        result=$?
        name="${test#test_}"
        name="${name//_/ }"
        case $result in
            0) passed=$((passed + 1)); echo "  ok       $name" ;;
            "$SKIPPED") skipped=$((skipped + 1)); echo "  skipped  $name ($message)" ;;
            *)
                failed=$((failed + 1))
                echo "  FAILED   $name"
                sed 's/^/             /' <<<"$message" ;;
        esac
        rm -rf "$SCRATCH"
    done
done

echo
echo "$passed passed, $failed failed, $skipped skipped"
((failed == 0))
