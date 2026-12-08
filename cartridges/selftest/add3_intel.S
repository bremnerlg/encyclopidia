    .intel_syntax noprefix
    .text
    .globl add3
add3:
    lea eax, [rdi + rsi]
    add eax, edx
    ret
