# Logs

What happened, when, and how it ended.

[Home](../README.md) · [Running programs](running-programs.md) · **Logs** · [Common problems](common-problems.md) · [How the scripts work](how-it-works.md)

| File | Records |
| --- | --- |
| `logs/run.log` | Each compile, the compiler's messages, and how each program ended |
| `logs/install.log` | Each installation, with everything `apt` said |

The scripts create both, next to `run.sh`.

## How to read them

Each line from the scripts has the time, a level (`INFO` or `ERROR`) and a message:

```text
2027-01-01 04:07:43 INFO  compile /home/you/experiments/cobol/hello.cob
2027-01-01 04:07:43 INFO  run hello
2027-01-01 04:07:43 INFO  hello ended with exit code 0 after 0 s
```

Lines without a time come straight from a compiler or from `apt`, and belong to the line with a time above them.

## Useful commands

```bash
tail -n 20 logs/run.log          # the last 20 lines
tail -f logs/run.log             # follow along; Ctrl+C to stop
grep ERROR logs/*.log            # everything that went wrong
less logs/install.log            # read it all; q to leave
```

`tail -f` is handy in a second SSH session while you work in the first.

## What isn't recorded

What a program prints, what you type into it, and the arguments you give it are left out, because they can be large or private. To keep a program's output, save it yourself:

```bash
./run.sh fortran/heat.f90 > heat.txt             # only to the file
./run.sh fortran/heat.f90 | tee heat.txt         # to the file and the screen
```

## Clearing them

The logs grow until you delete them, and you can do that at any time:

```bash
rm -r logs
```

Git ignores the folder, so logs never end up in a commit. If the scripts can't write to it, they warn you and carry on without a log.
