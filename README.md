# experiments

Starter kits for older, specialized languages that are still in use. Each folder has example programs to change and build on, and everything works in a terminal over SSH.

| Folder | Language | Still used for | Compiler |
| --- | --- | --- | --- |
| [cobol](cobol) | COBOL | Banking, payroll, government | GnuCOBOL |
| [fortran](fortran) | Fortran | Weather, physics, engineering | GNU Fortran |
| [ada](ada) | Ada | Aircraft, trains, defense | GNAT |
| [assembly](assembly) | x86-64 assembly | Boot code, drivers, tight loops | NASM |

## Install

This needs Ubuntu on a 64-bit Intel or AMD processor. Install one language, or all of them:

```bash
./install.sh cobol
./install.sh all
```

`cobol/install.sh` and its three siblings do the same for their own folder.

The script shows what apt would install or upgrade, and asks before it does so. It never removes packages and never forces anything. If apt refuses, the script shows apt's reason, changes nothing, and goes on to the next language.

## Write and run

```bash
./run.sh cobol/hello.cob                          # compile and run
./run.sh cobol/payroll.cob cobol/employees.txt    # pass arguments to the program
echo "hello there" | ./run.sh assembly/uppercase.asm  # send it text
./run.sh --build fortran/heat.f90                 # only compile
./run.sh                                          # list all programs
./run.sh cobol                                    # list the COBOL programs
```

## Add your own program

1. Copy an example. The new name can be anything, but keep the ending, because it tells `run.sh` the language.

   ```bash
   cp cobol/hello.cob cobol/greeting.cob
   ```

2. Change it, for example with `nano cobol/greeting.cob`. The comment on the first line is what the program list shows.
3. Run it. If it doesn't compile, the message names the line to fix.

   ```bash
   ./run.sh cobol/greeting.cob
   ```

Two languages have a rule of their own:

- **COBOL:** code must sit in columns 8 to 72, which dates from punched cards. Column 7 is for marking comments. Start headings such as `PROCEDURE DIVISION.` in column 8 and statements in column 12. Anything past column 72 is ignored, and `run.sh` warns you about it. A file can't be named after a word of the C language, such as `double.cob` or `long.cob`, because the compiler goes through C. To write without columns, make the first line `>>SOURCE FORMAT IS FREE`, starting in column 8.
- **Ada:** the file name must match the procedure name, in lower case. `procedure Greeting` goes in `greeting.adb`.

### Programs made of several files

Give the program its own folder, name the file it starts from `main`, such as `main.f90`, and run the folder. [fortran/temperatures](fortran/temperatures) is an example:

```bash
./run.sh fortran/temperatures
```

`run.sh` compiles every file of that language in the folder, except those named `test_` something. Running such a test file builds it with the rest of the folder in place of `main`:

```bash
./run.sh fortran/temperatures/test_conversions.f90
```

## Run the tests

```bash
./test.sh                 # all tests
./test.sh cobol install   # only some: ada, assembly, cobol, fortran, install or run
```

This installs nothing. Tests for a language whose compiler is missing are skipped. The tests are in [tests](tests), one file for each group.

## The payroll data

`cobol/payroll.cob` reads a file with one employee per line and no separators, as in [cobol/employees.txt](cobol/employees.txt):

| Columns | Holds | Example |
| --- | --- | --- |
| 1 to 20 | Name, filled up with spaces | `Ada Lovelace` |
| 21 to 23 | Hours | `040` is 40 hours |
| 24 to 28 | Hourly rate in cents | `04500` is 45.00 |

Use plain letters in names. An accented letter takes up two columns and shifts the rest of the line.

## Logs

- `logs/run.log` records each compile, the compiler's messages, and how each program ended. It doesn't record what a program prints, or its arguments.
- `logs/install.log` records each installation and apt's output.

Compiled programs go to `build/`. Git ignores both folders, and you can delete them at any time.
