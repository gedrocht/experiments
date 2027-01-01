; Print the first 20 Fibonacci numbers.
; Shows a loop, a function, and turning a number into text by hand.

        global  _start

count   equ     20

        section .bss
buffer: resb    21                      ; up to 20 digits and a line end
buffer_end:

        section .text
; The kernel overwrites rax, rcx and r11, so the loop keeps its values in other
; registers.
_start:
        xor     r12d, r12d              ; this number
        mov     r13d, 1                 ; next number
        mov     ebx, count
.next:
        mov     rax, r12
        call    print_number
        mov     rax, r12
        add     rax, r13                ; this + next
        mov     r12, r13
        mov     r13, rax
        dec     ebx
        jnz     .next

        mov     eax, 60                 ; exit
        xor     edi, edi
        syscall

; Print the unsigned number in rax and end the line.
; Dividing by 10 gives the last digit first, so the text is built backwards.
print_number:
        lea     rsi, [rel buffer_end - 1]
        mov     byte [rsi], 10
        mov     ecx, 10
.digit:
        xor     edx, edx                ; div uses rdx and rax together
        div     rcx                     ; rax = rest, rdx = last digit
        add     dl, '0'
        dec     rsi
        mov     [rsi], dl
        test    rax, rax
        jnz     .digit

        mov     eax, 1                  ; write
        mov     edi, 1
        lea     rdx, [rel buffer_end]
        sub     rdx, rsi                ; length
        syscall
        ret
