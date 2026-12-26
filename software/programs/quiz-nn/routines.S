// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    slli    t0, a0, 3
    add     t0, t0, a0

    slli    t1, t0, 2
    add     t1, t1, t0

    slli    t0, t0, 7
    add     t0, t0, t1

    add     a0, t0, a1
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7
    slli    t1, a0, 1
    add     t0, t0, t1

    lui     t1, %hi(quiz_states)
    addi    t1, t1, %lo(quiz_states)

    add     a0, t0, t1
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)

    # Destination address
    slli    t1, a0, 7
    slli    t2, a0, 1
    add     t1, t1, t2
    add     t1, t1, t0

    # Source address
    slli    t2, a1, 7
    slli    t3, a1, 1
    add     t2, t2, t3
    add     t2, t2, t0

    # Copy the first 128 bytes
    .irp offset, 0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120
        lw      t3, \offset(t2)
        lw      t4, \offset+4(t2)
        sw      t3, \offset(t1)
        sw      t4, \offset+4(t1)
    .endr

    # Copy the remaining two bytes
    lhu     t3, 128(t2)
    sh      t3, 128(t1)

    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    bgez    a1, .Lmul16_positive
    neg     a0, a0
    neg     a1, a1

.Lmul16_positive:
    li      t0, 0

    .rept 6
        andi    t1, a1, 1
        beqz    t1, 1f
        add     t0, t0, a0
1:
        slli    a0, a0, 1

        andi    t1, a1, 2
        beqz    t1, 2f
        add     t0, t0, a0
2:
        srli    a1, a1, 2
        beqz    a1, .Lmul16_done
        slli    a0, a0, 1
    .endr

    add     t0, t0, a0

.Lmul16_done:
    mv      a0, t0
    ret
    .size quiz_mul16, .-quiz_mul16
        .macro NET_MUL bits
        li      t1, 0
        .set    net_bit, 0
        .rept   \bits
            slli    t0, a1, (31-net_bit)
            bgez    t0, 1f
            slli    t0, a0, net_bit
            add     t1, t1, t0
1:
            .set    net_bit, net_bit+1
        .endr
        mv      a0, t1
    .endm
    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    quiz_net:
    addi    sp, sp, -32
    sw      s0, 24(sp)
    sw      s1, 20(sp)
    sw      s2, 16(sp)
    sw      s3, 12(sp)
    sw      s4, 8(sp)
    sw      s5, 4(sp)

    # Initialize input and parameters
    mv      s0, a0
    mv      s1, a1
    addi    s3, a1, 50
    li      s4, 8

    # acc = B2 * 4096
    lh      s2, 48(s1)
    slli    s2, s2, 12

.Lnet_loop:
    # z = ((W[j] * u) >> 12) + B[j]
    lh      a0, 0(s1)
    mv      a1, s0
    NET_MUL 13

    srai    a0, a0, 12
    lh      t0, 16(s1)
    add     a0, a0, t0

    # t = z + 16384
    li      t0, 16384
    add     a0, a0, t0

    # Clamp t to [0, 32767]
    bgez    a0, .Lnet_upper
    li      a0, 0
    j       .Lnet_index

.Lnet_upper:
    li      t0, 32767
    bge     t0, a0, .Lnet_index
    mv      a0, t0

.Lnet_index:
    srli    t0, a0, 10
    andi    a1, a0, 1023

    # Address of TAB[i]
    slli    t0, t0, 1
    add     t0, s3, t0

    lh      s5, 0(t0)
    lh      t1, 2(t0)

    # Interpolation with a 10-bit multiplier
    sub     a0, t1, s5
    NET_MUL 10

    srai    a0, a0, 10
    add     a1, a0, s5

    # Handle signed activation
    lh      a0, 32(s1)
    bgez    a1, .Lnet_positive
    neg     a0, a0
    neg     a1, a1

.Lnet_positive:
    NET_MUL 13

    add     s2, s2, a0

    # Next neuron
    addi    s1, s1, 2
    addi    s4, s4, -1
    bnez    s4, .Lnet_loop

    srai    a0, s2, 12

    lw      s5, 4(sp)
    lw      s4, 8(sp)
    lw      s3, 12(sp)
    lw      s2, 16(sp)
    lw      s1, 20(sp)
    lw      s0, 24(sp)
    addi    sp, sp, 32
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    beqz    a0, .Ldfs_base

    addi    sp, sp, -16
    sw      ra, 12(sp)

    xor     t0, a1, a0
    sw      t0, 8(sp)

    addi    a0, a0, -1
    call    quiz_dfs

    lw      t0, 8(sp)
    lw      ra, 12(sp)
    add     a0, a0, t0

    addi    sp, sp, 16
    ret

.Ldfs_base:
    mv      a0, a1
    ret
    .size quiz_dfs, .-quiz_dfs
