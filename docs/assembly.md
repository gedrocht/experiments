# x86-64 assembly

You and the processor, with nothing in between.

[Home](../README.md) · [Getting started](getting-started.md) · [COBOL](cobol.md) · [Fortran](fortran.md) · [Ada](ada.md) · **Assembly**

## What it's for today

Few programs are written in assembly any more, but a few important parts of many programs are:

- **Video and audio.** The inner loops of [FFmpeg](https://github.com/FFmpeg/asm-lessons) are written by hand, because they run billions of times.
- **Kernels.** The code that [enters Linux](https://github.com/torvalds/linux/tree/master/arch/x86/entry) on a system call has to handle registers that other languages can't name.
- **Boot code**, which runs before there is a stack for a compiler to use.
- **Reading, rather than writing:** debugging, security research, and finding out what a compiler really produced.

## Set up and run

```bash
./install.sh assembly
./run.sh assembly/hello.asm
```

The assembler is NASM, which uses Intel's order: destination first, as in `mov rax, 1`. The GNU tools print AT&T syntax unless told otherwise, with the order reversed.

## What to know if you know another assembly

These programs use no C library. They start at `_start`, talk straight to the Linux kernel, and must end with an `exit` call, because there is nothing to return to.

### System calls

Put the number of the call in `rax` and its arguments in the other registers, then use `syscall`:

| Register | Holds |
| --- | --- |
| `rax` | The number of the call. Afterwards, its result; a small negative number is an error |
| `rdi`, `rsi`, `rdx` | Arguments 1, 2, 3 |
| `r10`, `r8`, `r9` | Arguments 4, 5, 6 |

**`syscall` destroys `rcx` and `r11`,** as well as `rax`. Keep what you need in another register. That is why [fibonacci.asm](../assembly/fibonacci.asm) counts in `ebx`.

The examples need only three calls:

| `rax` | Call | Arguments |
| --- | --- | --- |
| 0 | `read` | file, buffer, size |
| 1 | `write` | file, buffer, length |
| 60 | `exit` | exit code |

File 0 is standard input, 1 is standard output, and 2 is standard error.

### Details that surprise people

- Writing to a 32-bit register clears the upper half of the 64-bit one. So `mov eax, 1` sets all of `rax`, and `xor edi, edi` is the usual way to get zero in `rdi`.
- `[rel message]` addresses memory relative to the current instruction, the normal way in 64-bit code.
- `div rcx` divides `rdx:rax`, so clear `rdx` first.
- Labels that start with a dot, like `.next`, belong to the last full label, so the name can be used again elsewhere.

### NASM's own words

| Word | Does |
| --- | --- |
| `section .text` | Code |
| `section .rodata`, `.data` | Constants, variables with a starting value |
| `section .bss` | Memory that starts as zero |
| `db`, `resb` | Place bytes, reserve bytes |
| `equ` | Name a constant |
| `$` | The current address, so `$ - message` is the length of `message` |
| `global`, `extern` | Share a label with other files, use one from another file |

## The examples

| Program | Shows |
| --- | --- |
| [hello.asm](../assembly/hello.asm) | Two system calls |
| [fibonacci.asm](../assembly/fibonacci.asm) | A loop, a function, turning a number into text |
| [uppercase.asm](../assembly/uppercase.asm) | Reading input, a buffer, handling errors |

```bash
echo "hello there" | ./run.sh assembly/uppercase.asm
```

```text
HELLO THERE
```

## Build one yourself

Save this as `assembly/countdown.asm`:

```nasm
; Count down from 9 to 0.

        global  _start

        section .data
line:   db      "9", 10                 ; one digit and a line end

        section .text
_start:
.next:
        mov     eax, 1                  ; write
        mov     edi, 1
        lea     rsi, [rel line]
        mov     edx, 2
        syscall

        dec     byte [rel line]         ; the next lower digit
        cmp     byte [rel line], '0'
        jae     .next

        mov     eax, 60                 ; exit
        xor     edi, edi
        syscall
```

```bash
./run.sh assembly/countdown.asm
```

It prints 9 down to 0, one digit on each line. The program changes its own output text in memory, which is why `line` is in `.data` and not in `.rodata`.

Then try one of these:

1. Count up from 0 to 9 instead.
2. In `fibonacci.asm`, raise `count` to 100. After the 94th number the results go wrong. Why there?
3. Change `uppercase.asm` to print lower case.

## Look at the result

`objdump` comes with the linker and shows what a program became:

```bash
./run.sh --build assembly/hello.asm
objdump -d -M intel build/assembly/hello.asm/hello
```

```text
0000000000401000 <_start>:
  401000:	b8 01 00 00 00       	mov    eax,0x1
  401005:	bf 01 00 00 00       	mov    edi,0x1
```

It works on the programs in the other languages too. `run.sh` includes debugging information, so if you install `gdb`, it can step through your source line by line.

## Several files

Put the files in one folder with a `main.asm` that holds `_start`. Mark a label `global` in the file that has it, and `extern` in the file that uses it:

```nasm
        global  print_number            ; in print.asm, which has it
```

```nasm
        extern  print_number            ; in main.asm, which calls it
```

Then run the folder. `run.sh` assembles each file and links them together.

## Messages you may meet

| Message | Meaning |
| --- | --- |
| `invalid combination of opcode and operands` | That instruction doesn't exist in this form. Often an operand is missing, or both are memory |
| `cannot find entry symbol _start` | Add `global _start` |
| `was stopped by signal SEGV` | The program used an address it doesn't own, or ran past its last instruction because `exit` is missing |

## Go further

- [x86 instruction reference](https://www.felixcloutier.com/x86/), one page for each instruction.
- [Linux system calls](https://man7.org/linux/man-pages/man2/syscalls.2.html), and [how each processor passes their arguments](https://man7.org/linux/man-pages/man2/syscall.2.html).
- [FFmpeg's assembly lessons](https://github.com/FFmpeg/asm-lessons), which teach the vector instructions behind fast video code.
- [NASM manual](https://www.nasm.us/doc/).
