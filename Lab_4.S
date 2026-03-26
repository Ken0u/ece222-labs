# ------------------------------------------------------------------
# Student Information
# ------------------------------------------------------------------
# Lab number            : 04
# Group number          : 127
# Section number        : 208
# Student-1 name        : Aidan Ko
# Student-2 name        : Ken Ou
# ------------------------------------------------------------------
# -------------- YOUR CODE MUST BE WELL COMMENTED ------------------
# -------------- YOU MAY REMOVE UNNECESSARY COMMENTS ---------------
# ------------------------------------------------------------------

.section .text
.align 2
.globl _start

# --------------------------------------------------------------------------------------------------------------
# Constants and Register Definitions
# --------------------------------------------------------------------------------------------------------------
.equ GPIO_BASE_CTRL_ADDR,   0x10012000      # Base address for GPIO control registers
.equ GPIO_INPUT_EN,         0x04            # Offset to enable GPIO inputs
.equ GPIO_OUTPUT_EN,        0x08            # Offset to enable GPIO outputs
.equ GPIO_INPUT_VAL,        0x00            # Offset to read GPIO inputs
.equ GPIO_OUTPUT_VAL,       0x0C            # Offset to write GPIO outputs
.equ GPIO_LEDBAR_PINS,      0x00FC0C00      # LED Bar Pins (8)
.equ GPIO_PUSHBUTTON_S1,    0x00001000      # Pushbutton S1 (Bit 12)
.equ GPIO_FALL_EN,          0x20            # Offset to enable falling interrupts
.equ GPIO_FALL_PENDING,     0x24            # Offset for writing fall interrupt pending

.equ PLIC_BASE,             0x0C000000      # PLIC base address
.equ PLIC_THRESHOLD,        0x0C200000      # address for PLIC threshold
.equ PLIC_INTERRUPT_EN,     0x0C002000      # address to enable global interrupts
.equ PLIC_CLAIM,            0x0C200004      # address for PLIC claim register

_start:

li s0, GPIO_BASE_CTRL_ADDR # Load base GPIO address (s0 will always store base address)

# Set up mtvec with the address of the interrupt vector (S1_interrupt)
      la t0, S1_interrupt                 # Load the address of the interrupt handler 'S1_interrupt' into t0
                                          # S1_interrupt represents the Interrupt Service Routine (ISR) found at the bottom of the code
      csrw mtvec, t0                      # csrw: CSR write,  writes the value in register t0 (which is the 
                                          # address of the interrupt handler) to the mtvec register.                        
                                          # Set the mtvec register to th e address in t0 (S1_interrupt)
# Enable "External" machine interrupts in the mie register
      li t0, (1 << 11)                    # Set bit 11 to "1" and write it to t0
                                          # This bit (bit 11) corresponds to the external interrupt enable
      csrs mie, t0                        # csrs: CSR Set, it performs a bitwise OR between the current 
                                          # value of mie and the value in t0
                                          # Set bit 11 in the mie register (enable external interrupts)
# mtvec: Machine Trap Vector register, it stores the address of the interrupt handler
# directing the processor to jump to this address, S1_interrupt, when an interrupt occurs.

# Enable global machine interrupts (MIE, bit 3 of mstatus)
      csrr t0, mstatus                    # read the value of the mstatus into t0
      li t1, (1 << 3)                     # Set MIE (Machine Interrupt Enable)
                                          # (1<<3): this instruction puts "1" at the 3rd bit 
      or t0, t0, t1                       # add t0 "mstatus" to t1, where we actually are setting bit 3 to "1"
                                          # This sets the 3rd bit (MIE) in t0 without modifying other bits
      csrw mstatus, t0                    # Write the modified value in t0 back to the mstatus register

# ------------------------------Configure SW1 as an input------------------------------
# -----------------------------write the instructions here-----------------------------
li t0, GPIO_PUSHBUTTON_S1 # Load bits for pushbutton 1
sw t0, GPIO_INPUT_EN(s0) # Enable input for pushbutton 1

# -----------------------Configure GPIO LEDs pins as an output-------------------------
# -----------------------------write the instructions here-----------------------------
li t0, GPIO_LEDBAR_PINS # Load bits for all LEDBARs
sw t0, GPIO_OUTPUT_EN(s0) # Enable output for all LEDBARs

# ----------------------------Turn Off all LEDs in LED Bar-----------------------------
# -----------------------------write the instructions here-----------------------------
sw zero, GPIO_OUTPUT_VAL(s0) # Write to all GPIO outputs to turn them off

# ------------Enable Falling edge for S1: Remember S1 is a GPIO and not PLIC-----------
# -----------------------------write the instructions here-----------------------------
li t0, GPIO_PUSHBUTTON_S1 # Load bits for pushbutton 1
sw t0, GPIO_FALL_EN(s0) # Enable fall interrupts for pushbutton 1

# ----------------------------Enable PLIC for S1 interrupt-----------------------------
# -----------------------------write the instructions here-----------------------------
li t0, PLIC_INTERRUPT_EN # load plic address to enable global interrupts
li t1, (1 << 20) # load plic position for pushbutton s1 based on its plic id 12 + 8 = 20, offsetted by 8 because of the way this thing is designed (check page 48 of manual)
sw t1, 0(t0) # enable global interrupt for pushbutton s1

# ----------------Set PLIC priority for S1 interrupt to 7 "Highest Priority"-----------
# -----------The address is calculated according to: PLIC_BASE + 4 × S1_PLIC_ID--------
# -----------------------------write the instructions here-----------------------------
li t0, PLIC_BASE # load plic base address
li t1, 7 # load number 7 for highest priority interrupt
sw t1, 80(t0) # set pushbutton s1 to have priority of 7, offset is 80 because 80 = 4 * 20, 20 is the plic id of pushbutton s1

# -------------------------------Set PLIC threshold to 6-------------------------------
# -----------------------------write the instructions here-----------------------------
li t0, PLIC_THRESHOLD # load plic threshold address
li t1, 6 # load number 6 for interrupt priority threshold
sw t1, 0(t0) # set plic priority threshold to 6 so that only interrupts with priority >6 (e.g. 7) will work

# Initialize pseudo-random generator argument, delay count, and bit mask.
li a7, 0xABCD # Sets a7 to a 16-bit non-zero value; only the PRNG subroutine should modify a7
li a0, 399985 # For led flash rate to be 10 Hz, one cycle should take 0.1 second, so delay count (half cycle) should be (0.8M - (6 + 21 + 4) overhead) / 2 ~= 399985
li t2, GPIO_LEDBAR_PINS # all leds bit mask for toggling leds (WARNING: DO NOT MAKE THE MASK -1, BECAUSE IT MESSES UP THE INTERRUPTS FOR SOME REASON, which might have something to do with the push buttons)

main_program:                             
# -------------------Flashing the LEDS at a rate of 10 Hz (0.1 seconds)----------------
# -----------------------------write the instructions here----------------------------- 
      jal RandomNum # run rng to generate random number stored in a7
      lw t0, GPIO_OUTPUT_VAL(s0) # load led output bits
      xor t0, t0, t2 # toggle led output bits
      sw t0, GPIO_OUTPUT_VAL(s0) # change led output
      jal Delay # delay for sake of led flash rate
      j main_program # indefinitely loop main program

RandomNum: # rng
    addi sp, sp, -16
    sw ra, 12(sp)                  # Save return address

    li s4, 0x8000                  # Select bit 15 of a7
    and t1, a7, s4                 # Extract bit 15

    li s4, 0x2000                  # Select bit 13 of a7
    and t3, a7, s4                 # Extract bit 13

    slli t3, t3, 2                 # Shift extracted bit 13 left by 2
    xor t3, t1, t3                 # Combine with extracted bit 15

    li s4, 0x1000                  # Select bit 12 of a7
    and t1, a7, s4                 # Extract bit 12

    slli t1, t1, 3                 # Shift extracted bit 12 left by 3
    xor t3, t3, t1                 # Combine with previous result

    andi t1, a7, 0x0400            # Select bit 10 of a7
    slli t1, t1, 5                 # Shift bit 10 left by 5
    xor t3, t3, t1                 # Combine with previous result

    srli t3, t3, 15                # Shift result right by 15
    slli a7, a7, 1                 # Shift a7 left by 1
    or a7, a7, t3                  # Update a7 with new pseudo-random value

    lw ra, 12(sp)                  # Restore return address
    addi sp, sp, 16                # Restore stack pointer
    ret                            # Return from subroutine

Delay: # produce delay
	add t0, zero, zero              # Set loop counter to 0
	loop1:                          # Initialises loop                       
		addi t0, t0, 0x1            # Increments counter
		bne t0, a0, loop1           # If counter hasn't reached max value (specified in the argument a0), loop back
	ret

# Interrupt Service Routine (ISR) for S1 interrupt
S1_interrupt:
# ----------------------------- Save Registers to Stack -----------------------------
	addi sp, sp, -32 # push registers to stack
	sw a7, 0(sp)
	sw t0, 4(sp)
	sw t1, 8(sp)
	sw a0, 12(sp)
	sw t2, 16(sp)
	sw t3, 20(sp)
      sw ra, 24(sp)
      sw s4, 28(sp)

# -------------------------- Acknowledge Interrupt in PLIC --------------------------
li t0, PLIC_CLAIM # load address for PLIC claim register
lw t1, 0(t0) # read value of plic claim register to claim interrupt

# ----------------------------- Scale a7 and save it in a4 ---------------------------
      Scale:
            li t0, 0xFFFF # bit mask for last 16 bits
            and a7, a7, t0 # mask last 16 bits so that max value is 2^16 - 1 = 65535, which represents a current max countdown time of 6553.5 seconds
            li t2, 327 # load value of 327 to be used in scaling a7
            divu a7, a7, t2 # now current max countdown time is 65535 / 327 ~= 200.4 => 20 seconds due to integer division
            addi a7, a7, 50 # add 50, so max countdown time is 20 + 5 = 25 seconds, and min is 5 seconds
            mv a4, a7 # copy value of a7 into a4, which will be the countdown timer

# -------------------------- Complete the Interrupt in the PLIC --------------------------
# ------------------------ Clear the falling interrupt pending in the GPIO ---------------
li a0, 8000000 # delay count for a 1 second delay
li s1, 10 # value to check if countdown timer is <10
addi a4, a4, 10 # offset countdown timer due to how the countdown loop first subtracts 10
countdown: # display countdown on leds
      addi a4, a4, -10 # subtract 10 to update countdown timer (basically -1 second)

      sw zero, GPIO_OUTPUT_VAL(s0) # turn off all leds to prepare for next led display

	li t2, 0x3 # first 2 leds mask
	and t2, t2, a4 # isolate first 2 leds
	slli t2, t2, 0xA # shift 10 bits left to match position of output bits
	lw t3, GPIO_OUTPUT_VAL(s0) # load led output bits
	or t2, t2, t3 # change output bits
	sw t2, GPIO_OUTPUT_VAL(s0) # write to led output

	li t2, 0xFC # last 6 leds mask
	and t2, t2, a4 # isolate last 6 leds
	slli t2, t2, 0x10 # shift 16 bits left to match position of output bits
	lw t3, GPIO_OUTPUT_VAL(s0) # load led output bits
	or t2, t2, t3 # change output bits
	sw t2, GPIO_OUTPUT_VAL(s0) # write to led output

	jal Delay # 1 second delay during each countdown display
	
	bltu s1, a4, countdown # keep displaying countdown if greater than or equal to 10, else continue

sw zero, GPIO_OUTPUT_VAL(s0) # turn off all leds at the end

li t0, GPIO_PUSHBUTTON_S1 # Load bits for pushbutton 1
sw t0, GPIO_FALL_PENDING(s0) # write 1 to fall interrupt pending state to gpio to clear gpio pending for pushbutton s1

# ----------------------------- Restore Registers & Return --------------------------
      li t0, PLIC_CLAIM # load address for PLIC claim register
      sw t1, 0(t0) # write same value to plic claim register to acknowledge interrupt

	lw a7, 0(sp) # pop registers from stack
	lw t0, 4(sp)
	lw t1, 8(sp)
	lw a0, 12(sp)
	lw t2, 16(sp)
	lw t3, 20(sp)
      lw ra, 24(sp)
      lw s4, 28(sp)
	addi sp, sp, 32

    mret # Return from interrupt
