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
echo "hello there" | ./run.sh assembly/shout.asm  # send it text
./run.sh --build fortran/heat.f90                 # only compile
./run.sh                                          # list the programs
```

To start your own program, copy an example and change it. The language is chosen by the file's ending: `.cob` or `.cbl`, `.f90` or `.f`, `.adb`, `.asm`. In Ada, the file name must match the procedure name.

## Logs

- `logs/run.log` records each compile, the compiler's messages, and how each program ended. It doesn't record what a program prints, or its arguments.
- `logs/install.log` records each installation and apt's output.

Compiled programs go to `build/`. Git ignores both folders, and you can delete them at any time.
