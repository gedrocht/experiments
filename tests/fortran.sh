# Tests for the programs in fortran/.

test_hello() {
    need gfortran
    run ./run.sh fortran/hello.f90
    expect_status 0
    expect_same "Hello from Fortran!" "$output"
}

# The unit tests themselves are written in Fortran, next to the code they test.
test_temperature_conversions() {
    need gfortran
    run ./run.sh fortran/temperatures/test_conversions.f90
    expect_status 0
    expect_has "$output" "0 failed"
}

test_temperature_table() {
    need gfortran
    run ./run.sh fortran/temperatures
    expect_status 0
    expect_same "\
Celsius  Fahrenheit   Kelvin
    -40       -40.0   233.15
    -20        -4.0   253.15
      0        32.0   273.15
     20        68.0   293.15
     40       104.0   313.15
     60       140.0   333.15
     80       176.0   353.15
    100       212.0   373.15" "$output"
}

test_heat_spreads_and_the_ends_stay_cold() {
    need gfortran
    run ./run.sh fortran/heat.f90
    expect_status 0
    expect_same 13 "$(wc -l <<<"$output")"
    expect_same "    0 |                        @@@@@@@@@@@                         |" "${output%%$'\n'*}"
    expect_same 13 "$(grep -cE '^ *[0-9]+ \| .{58} \|$' <<<"$output")"
    # The last line is cooler in the middle, and warm over a wider part.
    local last="${output##*$'\n'}"
    expect_lacks "$last" "@"
    last="${last#*|}"
    last="${last//[ |]/}"
    ((${#last} > 11)) || give_up "the heat did not spread"
}

test_linear_equations() {
    need gfortran
    run ./run.sh fortran/linear_equations.f90
    expect_status 0
    expect_has "$output" "x, y, z =   2.000   3.000  -1.000"
    awk '/largest error/ { exit !($NF < 1e-12) }' <<<"$output" || give_up "the error is too large"
}

# Makes the second equation a copy of the first.
test_linear_equations_without_a_single_solution() {
    need gfortran
    sed -i 's/-3.0_real64, -1.0_real64,  2.0_real64/2.0_real64, 1.0_real64, -1.0_real64/' \
        fortran/linear_equations.f90
    run ./run.sh fortran/linear_equations.f90
    expect_status 1
    expect_has "$errors" "no single solution"
}
