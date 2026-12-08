.section .text
.globl dot3
.type dot3, @function

dot3:
    lw  t0, 0(a0)
    lw  t1, 4(a0)
    lw  t2, 8(a0)
    lw  t3, 0(a1)
    lw  t4, 4(a1)
    lw  t5, 8(a1)
    mul  t0, t0, t3
    mul  t1, t1, t4
    mul  t2, t2, t5
    add  t0, t0, t1
    add  t0, t0, t2
    add  a0, t0, zero
    ret
