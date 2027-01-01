; Copy standard input to standard output in capital letters.
;     echo "hello there" | ./run.sh assembly/uppercase.asm
; Without a pipe, type some lines and press Ctrl+D to end.

        global  _start

size    equ     4096

        section .bss
buffer: resb    size

        section .text
_start:
.read:
        xor     eax, eax                ; 0 = read
        xor     edi, edi                ; from standard input
        lea     rsi, [rel buffer]
        mov     edx, size
        syscall
        test    rax, rax
        jz      .done                   ; nothing left
        js      .failed                 ; the kernel reports errors below zero

        mov     rbx, rax                ; bytes left to write
        lea     rsi, [rel buffer]
        xor     ecx, ecx
.letter:
        mov     al, [rsi + rcx]
        cmp     al, 'a'
        jb      .keep
        cmp     al, 'z'
        ja      .keep
        sub     byte [rsi + rcx], 'a' - 'A'
.keep:
        inc     rcx
        cmp     rcx, rbx
        jb      .letter

.write:                                 ; write may stop early, so repeat it
        mov     eax, 1
        mov     edi, 1
        mov     rdx, rbx
        syscall
        test    rax, rax
        jle     .failed
        add     rsi, rax
        sub     rbx, rax
        jnz     .write
        jmp     .read

.failed:
        mov     edi, 1
        jmp     .exit
.done:
        xor     edi, edi
.exit:
        mov     eax, 60
        syscall
