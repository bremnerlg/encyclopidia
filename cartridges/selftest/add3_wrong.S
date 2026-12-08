    .intel_syntax noprefix
    .text
    .globl add3
add3:
    lea eax, [rdi + rsi]
    sub eax, edx
    ret
