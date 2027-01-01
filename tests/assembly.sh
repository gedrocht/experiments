# Tests for the programs in assembly/.

test_hello() {
    need nasm ld
    run ./run.sh assembly/hello.asm
    expect_status 0
    expect_same "Hello from assembly!" "$output"
}

test_fibonacci() {
    need nasm ld
    run ./run.sh assembly/fibonacci.asm
    expect_status 0
    expect_same "0 1 1 2 3 5 8 13 21 34 55 89 144 233 377 610 987 1597 2584 4181" \
        "$(paste -sd ' ' <<<"$output")"
}

# 94 numbers is as far as 64 bits go. The last one fills all 20 digits.
test_fibonacci_prints_20_digits() {
    need nasm ld
    sed -i 's/^count   equ     20/count   equ     94/' assembly/fibonacci.asm
    run ./run.sh assembly/fibonacci.asm
    expect_status 0
    expect_same 94 "$(wc -l <<<"$output")"
    expect_same 12200160415121876738 "${output##*$'\n'}"
}

# @ [ ` { are the neighbours of the letters in the ASCII table.
test_uppercase_changes_only_letters() {
    need nasm ld
    run ./run.sh assembly/uppercase.asm <<<'az AZ 09 @[`{ é'
    expect_status 0
    expect_same 'AZ AZ 09 @[`{ é' "$output"
}

test_uppercase_without_input() {
    need nasm ld
    run ./run.sh assembly/uppercase.asm </dev/null
    expect_status 0
    expect_same "" "$output"
}

# The program reads 4096 bytes at a time, so this takes several rounds.
test_uppercase_copies_large_input() {
    need nasm ld
    seq -f 'line %g abc' 1 20000 >input.txt
    run ./run.sh assembly/uppercase.asm <input.txt
    expect_status 0
    tr a-z A-Z <input.txt | cmp - "$SCRATCH/output" || give_up "the copy differs"
}

test_uppercase_reports_read_and_write_errors() {
    need nasm ld
    run ./run.sh --build assembly/uppercase.asm
    expect_status 0
    build/assembly/uppercase.asm/uppercase <"$KIT" >/dev/null
    expect_same 1 $?
    build/assembly/uppercase.asm/uppercase <<<"text" >/dev/full
    expect_same 1 $?
}
