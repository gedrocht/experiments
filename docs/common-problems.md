# Common problems

What the message means, and what to do. For mistakes in your code, see the end of the guide for [COBOL](cobol.md#messages-you-may-meet), [Fortran](fortran.md#messages-you-may-meet), [Ada](ada.md#messages-you-may-meet) or [assembly](assembly.md#messages-you-may-meet).

[Home](../README.md) · [Getting started](getting-started.md) · [Running programs](running-programs.md) · [Logs](logs.md) · **Common problems**

## Installing

### `Unable to locate package` or `has no installation candidate`

Ubuntu's list of packages is missing or old. Refresh it and try again:

```bash
sudo apt-get update
./install.sh cobol
```

If it still can't be found, the `universe` part of Ubuntu's packages may be switched off. GnuCOBOL, GNAT and NASM are in it:

```bash
sudo add-apt-repository universe
```

### `Failed to fetch` or `Temporary failure resolving`

The download failed because of the network. Nothing is broken: run `./install.sh` again.

### `apt refuses to install`

The lines below it are `apt`'s own reason. Usually another package on the computer conflicts, or an earlier installation was left half done. Nothing was changed. This shows what is wrong without changing anything:

```bash
sudo apt-get check
```

Be careful with advice that removes packages to make room: read the list of what would be removed first. `install.sh` never does this for you.

### `Could not get lock`

Another program is installing something, often Ubuntu's automatic updates. Wait a few minutes and try again.

### `this script needs apt-get`

The script only works on Ubuntu and Debian. On another system, install the compiler its own way. `run.sh` only needs `cobc`, `gfortran`, `gnatmake`, or `nasm` and `ld`.

## Running

### `cobc was not found` (or `gfortran`, `gnatmake`, `nasm`)

That language isn't installed yet. The message shows the command that installs it.

### `no such file or folder`

Paths start from the folder you are in. Check where you are with `pwd`, and go back to the `experiments` folder. If only the ending is missing, `run.sh` suggests the full name.

### `can't tell the language of`

The name needs an ending that `run.sh` knows. See [the list](running-programs.md#your-own-programs).

### `Permission denied` on `./run.sh`

The file lost its mark as a program, which happens when files are copied through Windows or downloaded as a ZIP:

```bash
chmod +x run.sh install.sh test.sh */install.sh
```

### `'bash\r': No such file or directory`

The script has Windows line endings. Get the files with `git clone` on the Linux computer itself, which avoids this, or repair them:

```bash
sed -i 's/\r$//' run.sh install.sh test.sh */install.sh lib/log.sh tests/*.sh
```

### `cannot write to` or `nothing will be logged`

The `build` or `logs` folder belongs to another user, probably `root`. Take them back:

```bash
sudo chown -R "$USER" build logs
```

### Nothing happens

The program is probably waiting for you to type something. `uppercase.asm` does this when nothing is piped into it. Type, press Enter, and end the input with **Ctrl+D**. To stop the program instead, press **Ctrl+C**.

### It stops when the SSH connection drops

Programs end with the session that started them. For a long run, use `tmux`, which keeps going without you:

```bash
tmux                            # start, then run your program in it
tmux attach                     # come back to it after reconnecting
```

### The program was stopped by a signal

| Signal | Meaning |
| --- | --- |
| `INT` | You pressed Ctrl+C |
| `SEGV` | It used memory it doesn't own. In assembly, check your addresses |
| `FPE` | In assembly, a division by zero, or a result too large for `div` |
| `KILL` | Something stopped it by force, often Linux because memory ran out |

## Still stuck?

`logs/run.log` and `logs/install.log` have the full story. See [Logs](logs.md).
