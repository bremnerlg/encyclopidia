    .text
    .global add3
    .type add3, @function
    .align 4
add3:
    entry a1, 32
    movi a5, 0
    l32i a2, a5, 0
    retw.n
