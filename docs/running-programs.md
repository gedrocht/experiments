# Running programs

Everything `run.sh` can do.

[Home](../README.md) · [Getting started](getting-started.md) · **Running programs** · [Logs](logs.md) · [Common problems](common-problems.md)

## At a glance

| You want to | Command |
| --- | --- |
| Compile and run a program | `./run.sh cobol/hello.cob` |
| Give the program arguments | `./run.sh cobol/payroll.cob cobol/employees.txt` |
| Send it text | `echo "hello there" \| ./run.sh assembly/uppercase.asm` |
| Save what it prints | `./run.sh fortran/heat.f90 > heat.txt` |
| Run a program made of several files | `./run.sh fortran/temperatures` |
| Only check that it compiles | `./run.sh --build fortran/heat.f90` |
| List all programs | `./run.sh` |
| List one language | `./run.sh ada` |
| Stop a program | Press **Ctrl+C** |

What the program prints goes to standard output. Messages from the compiler and from `run.sh` go to standard error, so they don't end up in a saved file.

## Your own programs

Put a new file in the folder of its language. The ending of the name tells `run.sh` which compiler to use:

| Language | Endings |
| --- | --- |
| COBOL | `.cob` `.cbl` |
| Fortran | `.f90` `.f95` `.f03` `.f08` for today's layout, `.f` `.for` for the old punched-card layout |
| Ada | `.adb` |
| Assembly | `.asm` |

Start the file with a comment. Its first line becomes the description in the program list, and a line in it that starts with `./run.sh` (or pipes into it) is shown as the way to run the program:

```fortran
! Average, smallest and largest of the numbers you type.
!     echo "3 4 8" | ./run.sh fortran/average.f90
```

```text
  echo "3 4 8" | ./run.sh fortran/average.f90
      Average, smallest and largest of the numbers you type.
```

`run.sh` looks for both in the first eight lines of the file.

## Programs made of several files

1. Make a folder for the program inside the language's folder.
2. Name the file that it starts from `main`, such as `main.f90`.
3. Add the other files, all in the same language.
4. Run the folder.

[fortran/temperatures](../fortran/temperatures) is an example:

```bash
./run.sh fortran/temperatures
```

The order of the files doesn't matter. The guides show how one file uses another in [COBOL](cobol.md#several-files), [Fortran](fortran.md#several-files), [Ada](ada.md#several-files) and [assembly](assembly.md#several-files).

Without a `main` file, a folder is only a collection of separate programs, like `cobol/` itself. Running it lists them.

### Tests

A file whose name starts with `test_` is left out of the program. If you run it, it is built with the folder's other files in place of `main`, so it can call the same code:

```bash
./run.sh fortran/temperatures/test_conversions.f90
```

To run all the tests that come with the kits, use `./test.sh`. See [Tests](how-it-works.md#tests).

## Exit codes

Every program ends with a number: 0 for success, anything else for a problem. `run.sh` passes the program's number on, and mentions it if it isn't 0. To see it, type `echo $?` right after a run.

| Exit code | Meaning |
| --- | --- |
| 0 | Success |
| 1 or another small number | The program didn't compile, or ended with this number itself. The last message says which |
| 2 | Also: `run.sh` couldn't tell what to run, or only showed a list |
| 127 | The compiler isn't installed |
| 130 | You pressed Ctrl+C |
| 139 | The program touched memory it doesn't own |

## The finished program

Compiled programs are kept in `build/`, under the same path as the source. You can run one directly, and it starts without compiling:

```bash
./run.sh --build assembly/hello.asm
./build/assembly/hello.asm/hello
```

`build/` can be deleted at any time.
