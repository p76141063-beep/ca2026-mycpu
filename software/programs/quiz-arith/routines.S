// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    li      t0, 0

.Lmulu_loop:
    andi    t1, a1, 1
    beqz    t1, .Lmulu_bit1
    add     t0, t0, a0

.Lmulu_bit1:
    slli    a0, a0, 1
    andi    t1, a1, 2
    beqz    t1, .Lmulu_bit2
    add     t0, t0, a0

.Lmulu_bit2:
    slli    a0, a0, 1
    andi    t1, a1, 4
    beqz    t1, .Lmulu_bit3
    add     t0, t0, a0

.Lmulu_bit3:
    slli    a0, a0, 1
    andi    t1, a1, 8
    beqz    t1, .Lmulu_next
    add     t0, t0, a0

.Lmulu_next:
    slli    a0, a0, 1
    srli    a1, a1, 4
    bnez    a1, .Lmulu_loop

    mv      a0, t0
    ret
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    addi    sp, sp, -16
    sw      ra, 12(sp)

    bgez    a1, .Lqmul_positive
    neg     a1, a1
    neg     a0, a0

.Lqmul_positive:
    call    quiz_mulu

    srai    t0, a0, 31
    li      t1, 16384
    add     a0, a0, t1
    add     a0, a0, t0
    srai    a0, a0, 15

    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    li      t0, 0
    li      t1, 1
    srli    t2, a0, 1

.Ludiv_align:
    bltu    t2, a1, .Ludiv_loop
    slli    a1, a1, 1
    slli    t1, t1, 1
    j       .Ludiv_align

.Ludiv_loop:
    bltu    a0, a1, .Ludiv_skip
    sub     a0, a0, a1
    or      t0, t0, t1

.Ludiv_skip:
    srli    a1, a1, 1
    srli    t1, t1, 1
    bnez    t1, .Ludiv_loop

    mv      a1, a0
    mv      a0, t0
    ret
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    li      t0, 0
    li      t1, 0x40000000

.Lsqrt_align:
    bgeu    a0, t1, .Lsqrt_loop
    srli    t1, t1, 2
    bnez    t1, .Lsqrt_align
    j       .Lsqrt_done

.Lsqrt_loop:
    add     t2, t0, t1
    srli    t0, t0, 1
    bltu    a0, t2, .Lsqrt_skip

    sub     a0, a0, t2
    add     t0, t0, t1

.Lsqrt_skip:
    srli    t1, t1, 2
    bnez    t1, .Lsqrt_loop

.Lsqrt_done:
    mv      a1, a0
    mv      a0, t0
    ret
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    slt     t0, a0, a1
    neg     t0, t0
    xor     t1, a0, a1
    and     t1, t1, t0
    xor     a0, a1, t1
    ret
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    li      t0, 0

    srli    t1, a0, 16
    bnez    t1, .Lclz8
    addi    t0, t0, 16
    slli    a0, a0, 16

.Lclz8:
    srli    t1, a0, 24
    bnez    t1, .Lclz4
    addi    t0, t0, 8
    slli    a0, a0, 8

.Lclz4:
    srli    t1, a0, 28
    bnez    t1, .Lclz2
    addi    t0, t0, 4
    slli    a0, a0, 4

.Lclz2:
    srli    t1, a0, 30
    bnez    t1, .Lclz1
    addi    t0, t0, 2
    slli    a0, a0, 2

.Lclz1:
    slt     t1, a0, zero
    addi    t0, t0, 1
    sub     a0, t0, t1
    ret
    .size quiz_clz5, .-quiz_clz5
