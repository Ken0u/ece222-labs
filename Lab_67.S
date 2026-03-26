.globl _start
.align 2
t:
.word 0x237, 0x23C, 0x39, 0x21E, 0x239, 0x231, 0x3D, 0x236, 0x30, 0x1E, 0x23A, 0x38, 0x215, 0x37, 0x3F, 0x233, 0x227, 0x210, 0x22D, 0x238, 0x3E, 0x1C, 0x22A, 0x215, 0x22E, 0x21B, 0x0
_start:
li t0, 0x10012000
li t1, 0x0000023F
sw t1, 0x08(t0)
li t1, 0x0
sw t1, 0xC(t0)
sw t1, 0x38(t0)
la t3, t
x:
la t1, i
j:
lbu t2, 0(t1)
addi t1, t1, 0x1
bne t2, zero, s
addi sp, sp, -4
sw t0, 0(sp)
jal l
jal l
jal l
jal l
jal l
lw t0, 0(sp)
addi sp, sp, 4
j x
l:
li t0, 0x0
li t1, 0x1E8480
b:                      
addi t0, t0, 0x1
bne t0, t1, b
ret
s:
addi t2, t2, -0x41
slli t2, t2, 0x2
add t2, t3, t2
lw t2, 0(t2)
sw t2, 0xC(t0)
addi sp, sp, -8
sw t0, 0(sp)
sw t1, 4(sp)
jal l
lw t0, 0(sp)
lw t1, 4(sp)
addi sp, sp, 8
sw zero, 0xC(t0)
addi sp, sp, -8
sw t0, 0(sp)
sw t1, 4(sp)
jal l
lw t0, 0(sp)
lw t1, 4(sp)
addi sp, sp, 8
j j
i:
.asciz "TEST[MSG"