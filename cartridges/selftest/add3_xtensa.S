    .text
    .global add3
    .type add3, @function
    .align 4
add3:
    entry a1, 32
    add a2, a2, a3
    add a2, a2, a4
    retw.n
