# Tests for the programs in ada/.

test_hello() {
    need gnatmake
    run ./run.sh ada/hello.adb
    expect_status 0
    expect_same "Hello from Ada!" "$output"
}

test_altitude_refuses_to_break_its_limits() {
    need gnatmake
    run ./run.sh ada/altitude.adb
    expect_status 0
    expect_same "\
Climbed to 22000 ft = 6706 m
Climbed to 37000 ft = 11278 m
Refused: 5000 ft more would pass 40000 ft
Refused: 20000 ft is too much for one climb
Still safe at 37000 ft" "$output"
}

# The program says that feet and metres can't be mixed by accident.
test_altitude_does_not_compile_when_units_are_mixed() {
    need gnatmake
    sed -i 's/Height := Height + By;/Height := Height + To_Metres (By);/' ada/altitude.adb
    run ./run.sh --build ada/altitude.adb
    ((status != 0)) || give_up "it compiled"
    expect_has "$errors" 'invalid operand types for operator "+"'
}

# The order of the lines can differ, so sort them. Lost updates would only show
# up now and then, so run the program many times.
test_workers_never_lose_an_update() {
    need gnatmake
    local i
    run ./run.sh --build ada/workers.adb
    expect_status 0
    for i in {1..25}; do
        run build/ada/workers.adb/workers
        expect_status 0
        expect_same "\
Total: 6000 (expected 6000)
Worker 1 is done
Worker 2 is done
Worker 3 is done
Workers started" "$(LC_ALL=C sort <<<"$output")"
    done
}
