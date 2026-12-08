    .text
    .globl add3
    .type add3, @function
add3:
    leal (%rdi,%rsi), %eax
    addl %edx, %eax
    ret
