# Getting started

From a fresh SSH session to a program of your own, in about ten minutes.

[Home](../README.md) · **Getting started** · [Running programs](running-programs.md) · [Common problems](common-problems.md)

## 1. Get the files

Connect to the computer that will run the programs, then:

```bash
git clone https://github.com/gedrocht/experiments.git
cd experiments
```

Every command in these guides is typed in this `experiments` folder. To get the latest version later, run `git pull` in it.

## 2. Install a compiler

A compiler turns the text you write into a program the computer can run. Install the one for the language you want to try:

```bash
./install.sh cobol
```

It lists what `apt`, Ubuntu's package installer, would add or upgrade, and waits for your answer:

```text
cobol: apt would make these changes:
    install libncurses6 6.2-0ubuntu2.1
    install binutils-common 2.34-6ubuntu1.11
    ...
    install gnucobol 2.2-5
Go ahead? [y/N]
```

Type `y` and press Enter. Any other answer changes nothing. It may also ask for your password, because installing needs `sudo`. When it's finished, you see:

```text
cobol: ready
    Try: ./run.sh cobol/hello.cob
```

"Ready" means that the script has compiled and run the example, not only that the packages are there.

| Command | Installs |
| --- | --- |
| `./install.sh cobol` | GnuCOBOL, plus the C compiler it relies on |
| `./install.sh fortran` | GNU Fortran |
| `./install.sh ada` | GNAT, the GNU Ada compiler |
| `./install.sh assembly` | NASM and the linker |
| `./install.sh fortran ada` | Several at once |
| `./install.sh all` | All four |
| `./install.sh --yes all` | All four, without asking |

On a nearly empty Ubuntu 20.04, COBOL took 155 MB of disk space because it brought the C compiler with it. After that, Ada added 81 MB, Fortran 36 MB and assembly 3 MB.

It is safe to run again: a language that already works is left alone. The script never removes a package and never forces anything.

## 3. Run something

```bash
./run.sh cobol/hello.cob
```

```text
Hello from COBOL!
```

To see what else there is, run `./run.sh` on its own, or name a folder:

```bash
./run.sh fortran
```

## 4. Change something

Work on a copy, so that the original stays as it was:

```bash
cp cobol/hello.cob cobol/greeting.cob
nano cobol/greeting.cob
```

Change the text between the quotation marks. In `nano`, save with **Ctrl+O** then **Enter**, and leave with **Ctrl+X**. Then:

```bash
./run.sh cobol/greeting.cob
```

There is no separate compile step to remember. `run.sh` compiles the file again every time.

If you make a mistake, the message names the file and the line. Here, `DISPLAY` was typed as `DISPLY` on line 8:

```text
/home/you/experiments/cobol/greeting.cob: 8: error: unknown statement 'DISPLY'
```

`nano +8 cobol/greeting.cob` opens the file at that line.

## 5. Pick a language

Each guide explains how to read the language, walks through the examples, and has a program for you to build:

- [COBOL](cobol.md): records, reports and exact money
- [Fortran](fortran.md): arrays and number crunching
- [Ada](ada.md): programs that refuse to do the wrong thing
- [Assembly](assembly.md): you and the processor, with nothing in between

## Keeping your own programs

Git doesn't save your files until you tell it to. To record a program on your computer:

```bash
git add cobol/greeting.cob
git commit -m "Add my greeting"
```

Before the first commit, Git may ask you to set your name and email address, and it shows the commands for that.
