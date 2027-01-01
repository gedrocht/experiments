# How the scripts work

What happens inside `run.sh` and `install.sh`, and how to change them.

[Home](../README.md) · [Running programs](running-programs.md) · [Logs](logs.md) · [Common problems](common-problems.md) · **How the scripts work**

![run.sh finds the language from the file's ending, collects the source files, compiles them in a temporary folder, moves the result to build, runs it, and logs each step](images/run-steps.svg)

## run.sh

1. **Find the program.** A file is used as it is. For a folder, `run.sh` looks for a `main` file in it. Without one, it lists the programs and stops.
2. **Find the language** from the ending of the name.
3. **Collect the files.** If the folder has a `main` file and you run `main` or a `test_` file, the folder's other files of that language are added.
4. **Compile** in a new, empty folder inside `build/`.
5. **Move** the finished program into place. If compiling fails, the last working version stays. Two runs at once can't spoil each other's files.
6. **Run it** with the arguments you gave, and log how it ended. `run.sh` then ends with the same exit code.

`build/` repeats the path of each source file, so `cobol/hello.cob` and `ada/hello.adb` don't get in each other's way:

```text
cobol/hello.cob         ->  build/cobol/hello.cob/hello
fortran/temperatures    ->  build/fortran/temperatures/temperatures
```

### The compilers

To compile by hand, these are the commands in their simplest form. `run.sh` adds options that find mistakes early:

| Language | By hand | `run.sh` adds |
| --- | --- | --- |
| COBOL | `cobc -x hello.cob` | `-debug`: check limits and data while running |
| Fortran | `gfortran -o hello hello.f90` | `-Wall -Wextra`: more warnings. `-fcheck=all`: check array limits while running. `-g`: debugging information |
| Ada | `gnatmake hello.adb` | `-gnat2012`: the 2012 version of the language. `-gnatwa`: more warnings. `-gnata`: check promises while running. `-g` |
| Assembly | `nasm -f elf64 hello.asm` then `ld -o hello hello.o` | `-g -F dwarf`: debugging information |

Two languages need some extra work:

- **Fortran** modules must be compiled before the files that use them. `run.sh` compiles what it can, then tries the rest again, until everything is done or nothing more works.
- **COBOL** silently ignores everything past column 72. `run.sh` checks for that first and warns you.

## install.sh

For each language:

1. **Try the example.** If it runs, the language is ready and nothing else happens.
2. **See which packages are missing.** Only those are requested, so that `apt` has no reason to touch the others.
3. **Ask `apt` for its plan** with `--simulate`, which changes nothing, and show it to you.
4. **Install** after you agree, with `--no-remove`, so `apt` gives up rather than remove anything.
5. **Run the example** to prove that it works.

`cobol/install.sh` and its siblings only call the main script with their own language.

If one language fails, the script goes on with the next and lists the failures at the end. Run as `root`, it gives `logs/` and `build/` to the owner of the folder, so that you can still write to them.

## lib/log.sh

Both scripts load this file. It offers three functions:

| Function | Terminal | Log |
| --- | --- | --- |
| `log LEVEL "message"` | | Yes |
| `say "message"` | Yes | Yes |
| `fail "message"` | As an error | Yes |

`fail` only reports. The script decides for itself whether to stop.

## Add a language

Suppose you want to add Pascal, with the package `fp-compiler` and the command `fpc`:

1. Make a folder, `pascal/`, with a small `hello.pas` in it.
2. In `run.sh`:
   - Add the ending to `language_of`.
   - Add a case to `compile`. It runs in an empty folder and must leave the finished program there, named `program`. The source files are in `${sources[@]}`, with the one to start from first.
   - Add the folder to the loop in `usage`, so that its programs are listed.
   - If its comments start with a mark the other languages don't use, add it to the pattern in `describe`. For Pascal that is `\{`.
3. In `install.sh`, add the packages and the example to `install_language`, and the name to the list of arguments and to `all`.
4. Copy another language's `install.sh` into the folder and change the name in it.

## Safety

- Programs run as you, with everything your account may do and no time limit. Only run code you trust. For the same reason, don't connect `run.sh` directly to a web page.
- Stopping `run.sh` itself with `kill` leaves the program it started running. Ctrl+C stops both.

## Tests

`./test.sh` checks the example programs and both scripts. Name one or more groups to run only those:

```bash
./test.sh cobol install
```

Each group is a file in [tests](../tests), and each test in it is a function named `test_` something. A test works in its own copy of the kits, so it can't change your files. Nothing is installed: the install tests use a stand-in for `apt`, and tests for a missing compiler are skipped.

For a new language, add `tests/pascal.sh`, and add the folder to the `cp` line in `test.sh`.

To test the parts of your own program, see [Running programs](running-programs.md#tests).
