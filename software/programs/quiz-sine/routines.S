// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    srli    t0, a0, 16
    andi    t0, t0, 1
    li      t1, 0x7FFF
    add     a0, a0, t1
    add     a0, a0, t0
    srli    a0, a0, 16
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    a1, a0, 11
    andi    a1, a1, 1

    andi    a0, a0, 0x7FF

    sltiu   t0, a0, 1025
    bnez    t0, .Lfold_done

    neg     a0, a0
    andi    a0, a0, 0x7FF

.Lfold_done:
    ret
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    li      t0, 0

.Lmulq15_loop:
    andi    t1, a1, 1
    beqz    t1, .Lmulq15_bit1
    add     t0, t0, a0

.Lmulq15_bit1:
    slli    a0, a0, 1
    andi    t1, a1, 2
    beqz    t1, .Lmulq15_bit2
    add     t0, t0, a0

.Lmulq15_bit2:
    slli    a0, a0, 1
    andi    t1, a1, 4
    beqz    t1, .Lmulq15_bit3
    add     t0, t0, a0

.Lmulq15_bit3:
    slli    a0, a0, 1
    andi    t1, a1, 8
    beqz    t1, .Lmulq15_next
    add     t0, t0, a0

.Lmulq15_next:
    slli    a0, a0, 1
    srli    a1, a1, 4
    bnez    a1, .Lmulq15_loop

    srli    a0, t0, 15
    ret
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    addi    sp, sp, -16
    sw      ra, 12(sp)

    # u = x << 5
    slli    a0, a0, 5
    sw      a0, 0(sp)

    # u2 = mulq15(u, u)
    mv      a1, a0
    call    quiz_mulq15
    sw      a0, 4(sp)

    # t = B - mulq15(C, u2)
    li      a1, 2269
    call    quiz_mulq15
    li      t0, 20922
    sub     a0, t0, a0

    # t = A - mulq15(u2, t)
    lw      a1, 4(sp)
    call    quiz_mulq15
    li      t0, 51421
    sub     a0, t0, a0

    # p = mulq15(u, t)
    lw      a1, 0(sp)
    call    quiz_mulq15

    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_sinq, .-quiz_sinq
