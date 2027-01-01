# Tests for run.sh and its log.

# A program that ends with the given exit code.
write_exit_program() {
    printf '%s\n' '        global  _start' '        section .text' '_start: mov     eax, 60' \
        "        mov     edi, $2" '        syscall' >"$1"
}

test_usage() {
    run ./run.sh
    expect_status 2
    expect_has "$errors" "Usage: ./run.sh"
    run ./run.sh --help
    expect_status 0
    local program
    for program in cobol/{hello,interest,payroll}.cob fortran/{hello,heat,linear_equations}.f90 \
        fortran/temperatures ada/{hello,altitude,workers}.adb assembly/{hello,fibonacci,uppercase}.asm; do
        expect_has "$output" "./run.sh $program"
    done
    expect_lacks "$output" "test_"
}

test_listing_a_folder() {
    run ./run.sh cobol
    expect_status 2
    expect_has "$errors" "  ./run.sh cobol/hello.cob"$'\n'"      The smallest useful COBOL program."
    expect_has "$errors" "./run.sh cobol/payroll.cob cobol/employees.txt"
    expect_lacks "$errors" "fortran"
    run ./run.sh lib
    expect_status 2
    expect_has "$errors" "no programs in the folder lib"
}

test_wrong_file_names() {
    run ./run.sh cobol/hello
    expect_status 2
    expect_has "$errors" "no such file or folder: cobol/hello"
    expect_has "$errors" "Did you mean: ./run.sh cobol/hello.cob"
    run ./run.sh README.txt
    expect_status 2
    expect_has "$errors" "no such file or folder: README.txt"
    run ./run.sh cobol/employees.txt
    expect_status 2
    expect_has "$errors" "can't tell the language"
}

# Looks for programs in a folder that has all of this computer's, except nasm.
test_missing_compiler() {
    mkdir "$SCRATCH/bin"
    ln -sf /bin/* /usr/bin/* "$SCRATCH/bin"
    rm -f "$SCRATCH/bin/nasm"
    run env PATH="$SCRATCH/bin" ./run.sh assembly/hello.asm
    expect_status 127
    expect_has "$errors" "nasm was not found. Install it with: $KIT/install.sh assembly"
}

test_build_only() {
    need nasm ld
    run ./run.sh --build assembly/hello.asm
    expect_status 0
    expect_same "built $KIT/build/assembly/hello.asm/hello" "$output"
    expect_same "Hello from assembly!" "$(build/assembly/hello.asm/hello)"
}

test_compile_error() {
    need nasm ld
    echo "        nonsense here, 1" >assembly/broken.asm
    run ./run.sh assembly/broken.asm
    ((status != 0)) || give_up "expected an error"
    expect_has "$errors" "broken.asm:1:"
    expect_has "$errors" "error: broken did not compile"
    expect_has "$(<logs/run.log)" "broken.asm:1:"
    expect_same "" "$(find build -name 'work.*')"
}

test_exit_code_is_passed_on() {
    need nasm ld
    write_exit_program assembly/three.asm 3
    run ./run.sh assembly/three.asm
    expect_status 3
    expect_has "$errors" "three ended with exit code 3"
    # 139 would mean signal 11, but no signal has the number 200 - 128.
    write_exit_program assembly/large.asm 200
    run ./run.sh assembly/large.asm
    expect_status 200
    expect_has "$errors" "large ended with exit code 200"
}

test_crash_is_reported() {
    need nasm ld
    printf '%s\n' '        global  _start' '        section .text' '_start: mov     rax, [0]' \
        >assembly/crash.asm
    run ./run.sh assembly/crash.asm
    expect_status 139
    expect_has "$errors" "crash was stopped by signal SEGV"
}

test_arguments_arrive_unchanged() {
    need gfortran
    cat >fortran/arguments.f90 <<'END'
program arguments
    implicit none
    character(len=100) :: text
    integer :: i, length
    do i = 1, command_argument_count()
        call get_command_argument(i, text, length)
        print '(3a)', '<', text(:length), '>'
    end do
end program arguments
END
    run ./run.sh fortran/arguments.f90 "two words" "" "*" --build
    expect_status 0
    expect_same "<two words>"$'\n'"<>"$'\n'"<*>"$'\n'"<--build>" "$output"
}

test_works_from_any_folder_and_with_spaces() {
    need nasm ld
    mkdir "$SCRATCH/my programs"
    cp assembly/hello.asm "$SCRATCH/my programs/say hello.asm"
    ln -s "$KIT/run.sh" "$SCRATCH/link"
    cd "$SCRATCH/my programs" || give_up "no such folder"
    run ../link "say hello.asm"
    expect_status 0
    expect_same "Hello from assembly!" "$output"
    expect_same "say hello.asm" "$(ls)"
}

test_programs_with_the_same_name_do_not_mix() {
    need nasm ld
    mkdir assembly/other
    write_exit_program assembly/other/hello.asm 7
    run ./run.sh assembly/other/hello.asm
    expect_status 7
    run build/assembly/other/hello.asm/hello
    expect_status 7
    run ./run.sh assembly/hello.asm
    expect_status 0
}

test_cobol_warns_about_long_lines() {
    need cobc
    sed -i 's/DISPLAY "Hello from COBOL!"/&                                     TOO FAR/' cobol/hello.cob
    run ./run.sh cobol/hello.cob
    expect_status 0
    expect_has "$errors" "warning: hello.cob line 8 goes past column 72"
}

test_cobol_in_free_layout() {
    need cobc
    cat >cobol/free.cob <<'END'
       >>SOURCE FORMAT IS FREE
IDENTIFICATION DIVISION.
PROGRAM-ID. FREE-LAYOUT.
PROCEDURE DIVISION.
DISPLAY "This line of text is so long that it goes on well past column 72 of the file"
STOP RUN.
END
    run ./run.sh cobol/free.cob
    expect_status 0
    expect_has "$output" "well past column 72 of the file"
    expect_same "" "$errors"
}

# For each language, a folder with main, a helper, and a test file. Running the
# folder must use main, and running the test file must use that instead.
expect_main_and_test() {
    run ./run.sh "$1"
    expect_status 0
    expect_same "main helper" "$(tr -s ' \n' ' ' <<<"$output" | sed 's/ $//')"
    run ./run.sh "$1"/test_helper.*
    expect_status 0
    expect_same "test helper" "$(tr -s ' \n' ' ' <<<"$output" | sed 's/ $//')"
}

test_cobol_program_of_several_files() {
    need cobc
    mkdir cobol/several
    local file
    for file in main test_helper; do
        printf '       %s\n' "IDENTIFICATION DIVISION." "PROGRAM-ID. STARTER." "PROCEDURE DIVISION." \
            "    DISPLAY \"${file%_*}\"" '    CALL "HELPER"' "    STOP RUN." >"cobol/several/$file.cob"
    done
    printf '       %s\n' "IDENTIFICATION DIVISION." "PROGRAM-ID. HELPER." "PROCEDURE DIVISION." \
        '    DISPLAY "helper"' "    GOBACK." >cobol/several/helper.cob
    expect_main_and_test cobol/several
}

# a_user.f90 comes first by name, but needs the module from z_helper.f90.
test_fortran_program_of_several_files() {
    need gfortran
    mkdir fortran/several
    local file
    for file in main test_helper; do
        printf '%s\n' "program starter" "use a_user" "print '(a)', '${file%_*}'" "call use_it()" \
            "end program" >"fortran/several/$file.f90"
    done
    printf '%s\n' "module a_user" "use z_helper" "contains" "subroutine use_it()" "call helper()" \
        "end subroutine" "end module" >fortran/several/a_user.f90
    printf '%s\n' "module z_helper" "contains" "subroutine helper()" "print '(a)', 'helper'" \
        "end subroutine" "end module" >fortran/several/z_helper.f90
    expect_main_and_test fortran/several
}

test_ada_program_of_several_files() {
    need gnatmake
    mkdir ada/several
    local file
    for file in main test_helper; do
        printf '%s\n' "with Ada.Text_IO; with Helper;" "procedure $file is" "begin" \
            "   Ada.Text_IO.Put_Line (\"${file%_*}\");" "   Helper;" "end $file;" >"ada/several/$file.adb"
    done
    printf '%s\n' "with Ada.Text_IO;" "procedure Helper is" "begin" \
        '   Ada.Text_IO.Put_Line ("helper");' "end Helper;" >ada/several/helper.adb
    expect_main_and_test ada/several
}

test_assembly_program_of_several_files() {
    need nasm ld
    mkdir assembly/several
    local file
    for file in main test_helper; do
        printf '%s\n' "global _start" "extern helper" "section .rodata" "text: db '${file%_*}', 10" \
            "section .text" "_start:" "mov eax, 1" "mov edi, 1" "lea rsi, [rel text]" "mov edx, 5" \
            "syscall" "call helper" "mov eax, 60" "xor edi, edi" "syscall" >"assembly/several/$file.asm"
    done
    printf '%s\n' "global helper" "section .rodata" "text: db 'helper', 10" "section .text" "helper:" \
        "mov eax, 1" "mov edi, 1" "lea rsi, [rel text]" "mov edx, 7" "syscall" "ret" \
        >assembly/several/helper.asm
    expect_main_and_test assembly/several
}

test_log_records_runs_but_nothing_private() {
    need nasm ld
    run ./run.sh assembly/uppercase.asm secret-argument <<<"secret text"
    expect_status 0
    local log
    log="$(<logs/run.log)"
    expect_has "$log" "INFO  compile $KIT/assembly/uppercase.asm"
    expect_has "$log" "INFO  run uppercase"
    expect_has "$log" "INFO  uppercase ended with exit code 0 after"
    expect_lacks "${log,,}" "secret"
    expect_same "" "$(grep -vE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2} (INFO |ERROR) ' logs/run.log)"
    # A second run adds to the log.
    run ./run.sh missing
    expect_has "$(<logs/run.log)" "ERROR no such file or folder: missing"
    expect_has "$(<logs/run.log)" "$log"
}

# A file in the place of the logs folder makes it impossible to write, even for root.
test_runs_without_a_log() {
    need nasm ld
    : >logs
    run ./run.sh assembly/hello.asm
    expect_status 0
    expect_same "Hello from assembly!" "$output"
    expect_has "$errors" "warning: cannot write to"
}
