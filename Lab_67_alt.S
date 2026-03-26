.globl _start
.align 2
_start:
.equ GPIO_Base_Address, 0x10012000
.equ GPIO_INPUT_EN, 0x04
.equ GPIO_INPUT_VAL, 0x00 # read inputs here
.equ GPIO_OUTPUT_VAL, 0x0C # write outputs here
.equ GPIO_LED_1, 0x800 # LED bit mask
.equ GPIO_S1, 0x1000 # Button bit mask
# t0..t6 are caller-saved temporaries per convention
li t0, GPIO_Base_Address
addi t1, t0, GPIO_OUTPUT_VAL # LED OUT register
addi t2, t0, GPIO_INPUT_VAL # BTN IN register
li t3, GPIO_LED_1 # LED mask
li t4, GPIO_S1 # BTN mask

sw t4, GPIO_INPUT_EN(t0)
sw t3, 0x8(t0)
sw x0, 0(t1)

loop:
lw t5, 0(t2) # read inputs
and t5, t5, t4 # isolate button bit
bnez t5, led_off # 1 => not pressed (active-low)
sw t3, 0(t1) # pressed => LED ON
j loop
led_off:
sw x0, 0(t1) # not pressed => LED OFF
j loop