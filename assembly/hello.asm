; The smallest useful x86-64 program for Linux, in NASM's Intel-style syntax.
; There is no library: the program asks the kernel directly with "syscall".
; rax holds the call's number, and rdi, rsi and rdx hold its arguments.

        global  _start

        section .rodata
message:
        db      "Hello from assembly!", 10      ; 10 is the end of the line
length  equ     $ - message

        section .text
_start:
        mov     eax, 1                  ; 1 = write
        mov     edi, 1                  ; to standard output
        lea     rsi, [rel message]
        mov     edx, length
        syscall

        mov     eax, 60                 ; 60 = exit
        xor     edi, edi                ; exit code 0
        syscall
