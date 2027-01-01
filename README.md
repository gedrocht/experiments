# experiments

Starter kits for older, specialized languages that still run the world. Each folder holds small programs to read, run and change, and everything works in a plain terminal over SSH.

![A terminal running fortran/heat.f90, which draws heat spreading along a metal rod](docs/images/heat.svg)

| Language | Still used for | Start with | Guide |
| --- | --- | --- | --- |
| **COBOL** | Banking, payroll, government | `./run.sh cobol/hello.cob` | [COBOL guide](docs/cobol.md) |
| **Fortran** | Weather, physics, engineering | `./run.sh fortran/heat.f90` | [Fortran guide](docs/fortran.md) |
| **Ada** | Aircraft, trains, defense | `./run.sh ada/altitude.adb` | [Ada guide](docs/ada.md) |
| **x86-64 assembly** | Video codecs, kernels, boot code | `./run.sh assembly/hello.asm` | [Assembly guide](docs/assembly.md) |

There is also one thing for Windows: [halo2-voice](halo2-voice/README.md) makes a microphone sound like voice chat on the original Xbox, live.

## Quick start

You need Ubuntu on a 64-bit Intel or AMD processor. In this folder:

```bash
./install.sh cobol          # shows what it would install, then asks
./run.sh cobol/hello.cob    # compiles the program and runs it
```

```text
Hello from COBOL!
```

That is the whole routine: `install.sh` once for each language, then `run.sh` every time. To set up all four languages, use `./install.sh all`. To see every program you can run, use `./run.sh` on its own.

## Documentation

| Read this | To find out |
| --- | --- |
| [Getting started](docs/getting-started.md) | How to go from a fresh SSH session to a program you wrote yourself |
| [COBOL](docs/cobol.md), [Fortran](docs/fortran.md), [Ada](docs/ada.md), [Assembly](docs/assembly.md) | What each language is for today, how to read it, and a program to build |
| [Running programs](docs/running-programs.md) | Everything `run.sh` can do: arguments, input, programs made of several files |
| [Logs](docs/logs.md) | What is recorded, where, and how to read it |
| [Common problems](docs/common-problems.md) | What an error message means and how to fix it |
| [How the scripts work](docs/how-it-works.md) | What happens inside, and how to add a language |

## What is where

```text
install.sh      installs compilers
run.sh          compiles and runs programs
cobol/          one folder for each language, with its example programs
fortran/
ada/
assembly/
lib/log.sh      logging, shared by both scripts
test.sh         runs the tests in tests/
docs/           the guides
build/          compiled programs  (made by run.sh, not in Git)
logs/           what happened      (made by both scripts, not in Git)
```

## Run the tests

```bash
./test.sh                 # all tests
./test.sh cobol install   # only some: ada, assembly, cobol, fortran, install or run
```

This installs nothing. Tests for a language whose compiler is missing are skipped. The tests are in [tests](tests), one file for each group.
