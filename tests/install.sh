# Tests for install.sh. Stand-ins take the place of apt-get, dpkg-query, sudo
# and run.sh, so nothing is ever installed on this computer.

# The stand-ins keep their state in files: "calls" lists every use of apt-get,
# "packages" the installed packages, and "ready" the languages that work.
set_up() {
    STATE="$SCRATCH/state"
    export STATE
    mkdir "$STATE" "$SCRATCH/bin"
    touch "$STATE"/{calls,packages,ready}

    cat >"$SCRATCH/bin/apt-get" <<'END'
#!/usr/bin/env bash
echo "$*" >>"$STATE/calls"
packages=()
for argument in "${@:2}"; do [[ $argument == -* ]] || packages+=("$argument"); done
if [[ " $* " == *" --simulate "* ]]; then
    for package in "${packages[@]}"; do
        if [[ -e $STATE/refuse-$package ]]; then
            echo "E: Unable to correct problems, you have held broken packages."
            exit 100
        fi
        echo "Inst $package (1.2-3 Ubuntu:20.04/focal [amd64])"
    done
    echo "Inst old-library [1.0] (1.1 Ubuntu:20.04/focal [amd64])"
    exit 0
fi
[[ ! -e $STATE/download-fails ]] || { echo "E: Failed to fetch"; exit 100; }
echo "Setting up ${packages[*]}"
printf '%s\n' "${packages[@]}" >>"$STATE/packages"
[[ -e $STATE/stays-broken ]] || printf '%s\n' cobol fortran ada assembly >"$STATE/ready"
END
    cat >"$SCRATCH/bin/dpkg-query" <<'END'
#!/usr/bin/env bash
grep -qx "${@: -1}" "$STATE/packages" && echo -n installed
END
    printf '%s\n' '#!/usr/bin/env bash' 'exec "$@"' >"$SCRATCH/bin/sudo"
    cat >run.sh <<'END'
#!/usr/bin/env bash
grep -qx "$(basename "$(dirname "$1")")" "$STATE/ready"
END
    chmod +x "$SCRATCH"/bin/*
    PATH="$SCRATCH/bin:$PATH"
}

calls() {
    cat "$STATE/calls"
}

test_usage() {
    set_up
    run ./install.sh
    expect_status 2
    expect_has "$errors" "Usage: ./install.sh"
    run ./install.sh --help
    expect_status 0
    expect_has "$output" "Usage: ./install.sh"
    run ./install.sh cobol pascal
    expect_status 2
    expect_has "$errors" "unknown option or language: pascal"
    expect_same "" "$(calls)"
}

test_nothing_to_do_when_it_already_works() {
    set_up
    echo cobol >"$STATE/ready"
    run ./install.sh cobol
    expect_status 0
    expect_has "$output" "cobol: already installed"
    expect_has "$output" "Try: ./run.sh cobol/hello.cob"
    expect_same "" "$(calls)"
}

test_shows_the_plan_and_installs_after_yes() {
    set_up
    run ./install.sh assembly <<<"y"
    expect_status 0
    expect_has "$output" "    install nasm 1.2-3"
    expect_has "$output" "    upgrade old-library from 1.0 to 1.1"
    expect_has "$output" "assembly: ready"
    expect_same "\
install --simulate --no-remove --no-install-recommends nasm binutils
install --yes --no-remove --no-install-recommends nasm binutils" "$(calls)"
}

test_changes_nothing_without_a_yes() {
    set_up
    local answer
    for answer in "" n no yess; do
        : >"$STATE/calls"
        run ./install.sh assembly <<<"$answer"
        expect_status 1
        expect_has "$errors" "not installed, because the changes were not confirmed"
        expect_lacks "$(calls)" "--yes"
    done
    run ./install.sh assembly </dev/null
    expect_status 1
    expect_lacks "$(calls)" "--yes"
}

test_yes_option_does_not_ask() {
    set_up
    run ./install.sh --yes fortran
    expect_status 0
    expect_has "$(calls)" "install --yes --no-remove --no-install-recommends gfortran libc6-dev"
}

test_asks_only_for_missing_packages() {
    set_up
    printf '%s\n' gcc libc6-dev >"$STATE/packages"
    run ./install.sh --yes cobol
    expect_status 0
    expect_has "$(calls)" "--no-install-recommends gnucobol"
    expect_lacks "$(calls)" "gcc"
}

test_goes_on_when_apt_refuses_one_language() {
    set_up
    touch "$STATE/refuse-gnat"
    run ./install.sh --yes ada assembly
    expect_status 1
    expect_has "$errors" "ada: apt refuses to install: gnat gcc libc6-dev"
    expect_has "$errors" "    E: Unable to correct problems"
    expect_has "$errors" "not ready: ada"
    expect_has "$output" "assembly: ready"
    expect_lacks "$(calls)" "--yes --no-remove --no-install-recommends gnat"
    expect_has "$(<logs/install.log)" "E: Unable to correct problems"
}

test_reports_a_failed_installation() {
    set_up
    touch "$STATE/download-fails"
    run ./install.sh --yes assembly
    expect_status 1
    expect_has "$errors" "assembly: apt stopped with an error"
    expect_has "$(<logs/install.log)" "E: Failed to fetch"
}

test_checks_that_the_compiler_works_afterwards() {
    set_up
    touch "$STATE/stays-broken"
    run ./install.sh --yes assembly
    expect_status 1
    expect_has "$errors" "the packages are installed, but"
    expect_has "$errors" "not ready: assembly"
}

test_all_and_the_scripts_in_each_folder() {
    set_up
    printf '%s\n' cobol fortran ada assembly >"$STATE/ready"
    run ./install.sh all
    expect_status 0
    local language
    for language in cobol fortran ada assembly; do
        expect_has "$output" "$language: already installed"
    done
    for language in cobol fortran ada assembly; do
        run "$language/install.sh"
        expect_status 0
        expect_same "$language: already installed" "${output%%$'\n'*}"
    done
}

test_without_apt() {
    set_up
    local tool
    mkdir "$SCRATCH/few"
    for tool in bash dirname realpath mkdir date chown env; do
        ln -s "$(command -v "$tool")" "$SCRATCH/few/$tool"
    done
    run env PATH="$SCRATCH/few" ./install.sh cobol
    expect_status 1
    expect_has "$errors" "only works on Ubuntu and Debian"
}

test_log() {
    set_up
    run ./install.sh --yes assembly
    expect_status 0
    expect_has "$(<logs/install.log)" "INFO  assembly: installing nasm binutils"
    expect_has "$(<logs/install.log)" "Setting up nasm binutils"
    expect_has "$(<logs/install.log)" "INFO  assembly: ready"
}
