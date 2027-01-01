# Tests for the programs in cobol/.

# employee NAME HOURS CENTS: print one line of an employee file
employee() {
    printf '%-20s%s%s\n' "$1" "$2" "$3"
}

test_hello() {
    need cobc
    run ./run.sh cobol/hello.cob
    expect_status 0
    expect_same "Hello from COBOL!" "$output"
}

# Works the same table out in whole cents, and compares every line.
test_interest_is_exact_to_the_cent() {
    need cobc
    local year interest balance=100000 expected=
    for year in {1..10}; do
        interest=$(((balance * 425 + 5000) / 10000))
        balance=$((balance + interest))
        expected+="$year $((interest / 100)).$(printf %02d $((interest % 100)))"
        expected+=" $((balance / 100)).$(printf %02d $((balance % 100)))"$'\n'
    done
    run ./run.sh cobol/interest.cob
    expect_status 0
    expect_same "${expected%$'\n'}" "$(tr -d , <<<"$output" | awk '{ print $2, $4, $6 }')"
}

test_interest_stops_when_the_balance_gets_too_large() {
    need cobc
    sed -i 's/VALUE 1000.00/VALUE 9999999.00/' cobol/interest.cob
    run ./run.sh cobol/interest.cob
    expect_status 1
    expect_same "The balance is too large to store" "$output"
}

# Grace works 5 hours of overtime: (45 + 2.5) * 52.50 = 2493.75
test_payroll_report() {
    need cobc
    run ./run.sh cobol/payroll.cob cobol/employees.txt
    expect_status 0
    expect_same "\
Name                Hrs            Pay
Ada Lovelace         40       1,800.00
Grace Hopper         45       2,493.75
John Backus          38       1,567.50
Kathleen Booth       50       2,199.45
Total                         8,060.70" "$output"
}

test_payroll_overtime_starts_after_40_hours() {
    need cobc
    { employee Forty 040 01000; employee More 041 01000; employee None 000 01000; } >staff.txt
    run ./run.sh cobol/payroll.cob staff.txt
    expect_status 0
    expect_same "400.00 415.00 0.00" "$(awk '/^(Forty|More|None)/ { print $3 }' <<<"$output" | paste -sd ' ')"
}

test_payroll_rounds_half_a_cent_up() {
    need cobc
    employee Rounding 041 00001 >staff.txt    # 41.5 cents
    run ./run.sh cobol/payroll.cob staff.txt
    expect_status 0
    expect_has "$output" "Rounding             41           0.42"
}

test_payroll_leaves_out_bad_lines() {
    need cobc
    { employee Good 010 01000; echo; employee Letters 0x0 01000; employee Negative -10 01000
        echo "Too short"; employee Last 010 01000; } >staff.txt
    run ./run.sh cobol/payroll.cob staff.txt
    expect_status 1
    expect_has "$output" "Left out, bad hours or rate: Letters"
    expect_has "$output" "Left out, bad hours or rate: Negative"
    expect_has "$output" "Left out, bad hours or rate: Too short"
    expect_same 3 "$(grep -c "Left out" <<<"$output")"
    expect_has "$output" "Total                           200.00"
}

test_payroll_without_employees() {
    need cobc
    : >staff.txt
    run ./run.sh cobol/payroll.cob staff.txt
    expect_status 1
    expect_has "$output" "No employees to pay in staff.txt"
}

test_payroll_without_a_file() {
    need cobc
    run ./run.sh cobol/payroll.cob
    expect_status 2
    expect_has "$output" "Give the name of an employee file"
    run ./run.sh cobol/payroll.cob missing.txt
    expect_status 1
    expect_has "$output" "Cannot open missing.txt (file status 35)"
}

# One line can be at most 1,478,485.22, so 67 fit in the total and 68 don't.
test_payroll_stops_when_the_total_gets_too_large() {
    need cobc
    local i
    for i in {1..67}; do employee "Number $i" 999 99999; done >staff.txt
    run ./run.sh cobol/payroll.cob staff.txt
    expect_status 0
    expect_has "$output" "Total                    99,058,509.74"
    employee "Number 68" 999 99999 >>staff.txt
    run ./run.sh cobol/payroll.cob staff.txt
    expect_status 1
    expect_has "$output" "The total is too large for this report"
}
