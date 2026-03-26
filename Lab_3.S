# ------------------------------------------------------------------
# Student Information
# ------------------------------------------------------------------
# Lab number            : 3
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


_start:
    
    # GPIO Control Registers Memory Mapping
    # Refer to lab manual or SiFive FE310-G002 Manual v1p5
    # Define the GPIO control register base address and offsets
    # (Output enable, output value, input enable, input value, etc.)
    # -----------------------------write the instructions here-----------------------------
    .equ GPIO_BASE_CTRL_ADDR,   0x10012000      # Base address for GPIO control registers
    .equ GPIO_INPUT_EN,         0x04            # Offset to enable GPIO inputs
    .equ GPIO_OUTPUT_EN,        0x08            # Offset to enable GPIO outputs
	.equ GPIO_INPUT_VAL,        0x00            # Offset to read GPIO inputs
    .equ GPIO_OUTPUT_VAL,       0x0C            # Offset to write GPIO outputs

    # Define GPIO Pin Mapping for LEDs (8 LEDs in LED bar, LED6)
    # Optional: you may also configure the 7-segment display pins
    # -----------------------------write the instructions here-----------------------------
    .equ GPIO_LEDBAR_PINS,  0x00FC0C00          # LED Bar Pins (8)
    .equ GPIO_LEDBAR_LED_6, 0x00400000          # LEDBAR LED6 (Bit 22)

    # Configure the GPIO Outputs for all LEDs
    # -----------------------------write the instructions here-----------------------------
    li s0, GPIO_BASE_CTRL_ADDR # Load base GPIO address (s0 will always store base address)
    li t0, GPIO_LEDBAR_PINS # Load bits for all LEDBARs
    sw t0, GPIO_OUTPUT_EN(s0) # Enable output for all LEDBARs

    # Define GPIO Pin Mapping for Pushbuttons (S1, S2, and both)
    # -----------------------------write the instructions here-----------------------------
    .equ GPIO_PUSHBUTTONS,    0x00003000          # Pushbuttons (2)
    .equ GPIO_PUSHBUTTON_S1,  0x00001000          # Pushbutton S1 (Bit 12)
    .equ GPIO_PUSHBUTTON_S2,  0x00002000          # Pushbutton S2 (Bit 13)

    # Configure the GPIO Inputs for the pushbuttons used (S1, S2, or both)
    # -----------------------------write the instructions here-----------------------------
    li t0, GPIO_PUSHBUTTONS # Load bits for pushbuttons
    sw t0, GPIO_INPUT_EN(s0) # Enable input for pushbuttons

    # Turn off all LEDs
    # -----------------------------write the instructions here-----------------------------
    sw zero, GPIO_OUTPUT_VAL(s0) # Write to all GPIO outputs to turn them off

# ----------------------Initialize the pseudo-random number generator-----------------------
InitRandomNum:
    # Sets a7 to a 16-bit non-zero value; only the PRNG subroutine should modify a7
    li a7, 0xABCD

# -------------------Task 1: LED Binary Counter and GPIO Verification----------------------
Task_1:
    # -----------------------------write the instructions here-----------------------------
    add s1, zero, zero # counter
	li a0, 0xC3500 # 0.1s delay
	
    # note that the first 2 leds bits are separated from the last 6 leds bits in the output bits
	verification_loop:
		li t2, 0x3 # first 2 leds mask
		and t2, t2, s1 # isolate first 2 leds
		slli t2, t2, 0xA # shift 10 bits left to match position of output bits
        lw t3, GPIO_OUTPUT_VAL(s0) # load led output bits
		or t2, t2, t3 # change output bits
		sw t2, GPIO_OUTPUT_VAL(s0) # write to led output
		
		li t2, 0xFC # last 6 leds mask
		and t2, t2, s1 # isolate last 6 leds
		slli t2, t2, 0x10 # shift 16 bits left to match position of output bits
        lw t3, GPIO_OUTPUT_VAL(s0) # load led output bits
		or t2, t2, t3 # change output bits
		sw t2, GPIO_OUTPUT_VAL(s0) # write to led output

		addi s1, s1, 0x1 # increment counter

		jal Delay # 0.1s delay every led output

        sw zero, GPIO_OUTPUT_VAL(s0) # turn off all leds at an instant to prepare for next led display

        # check if pushbutton is pressed to see if user wants to transition to reflex meter
        lw t1, GPIO_INPUT_VAL(s0) # load input bits
        li t2, GPIO_PUSHBUTTON_S2 # load pushbutton 2 input bit mask
        and t1, t1, t2 # check if pushbutton 2 pressed
        beq t1, zero, Task_2 # if pushbutton 2 pressed (meaning t1 is 0, remember it's active low) go to reflex meter, else continue
		
		j verification_loop # verification loop continues indefinitely

# ----------------------------------Task 2: Reflex Meter-----------------------------------
Task_2:
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly if needed---------------------
    # -----------------Refer to the lab manual for more detail about stack-----------------
    jal ra, RandomNum # get random number and store in a7

# ----------------------------------------Scaling-------------------------------------------
# Scaling the randum number generated (a7) between 2 and 10 sec
Scale:
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly if needed---------------------
    # -----------------Refer to the lab manual for more detail about stack-----------------
	li t0, 0xF42400 # 2 second offset
	add a0, a7, zero # move a7 to a0 to send the value for led6 light up timing
    li t1, 0xFFFF # 16 bit mask
    and a0, a0, t1 # make sure random number range is 16 bits
	slli a0, a0, 0xA # left shift by log2(64000000/(2^16)) which is about 0xA to scale to ~0-8s
	add a0, a0, t0 # add offset to get a7 approximately within 2-10 second timing

    # ------------------------------------Complete the task--------------------------------
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly if needed---------------------
	jal Delay # delay with random time period (in a0) before led6 lights up
	
	li t0, GPIO_LEDBAR_LED_6 # led6 bit
	lw t1, GPIO_OUTPUT_VAL(s0) # load led output bits
	or t0, t0, t1 # turn on led6
	sw t0, GPIO_OUTPUT_VAL(s0) # write to output bits

	add s1, zero, zero # 0.1ms resolution timer counter (note that 1600 operations takes 0.1ms)
	
	li a0, 0x31C # delay subroutine count, since there are 6 operations in pushbutton_still_pressed/polling, 2 non-loop operations in delay, so there should be (1600 - 6 - 2)/2 loop iterations in the delay loop
	
	pushbutton_still_pressed: # check if pushbutton is still pressed (to prevent cheesing the reflex meter)
		lw t1, GPIO_INPUT_VAL(s0) # load input bits
        li t2, GPIO_PUSHBUTTON_S1 # load pushbutton 1 input bit mask
        and t1, t1, t2 # check if pushbutton 1 pressed
		jal Delay # delay for the 0.1ms resolution
		addi s1, s1, 0x1 # increment timer counter
		beq t1, zero, pushbutton_still_pressed # if pushbutton 1 still pressed (meaning t1 is 0, remember it's active low) go back to loop, else continue
	
	polling:
		lw t1, GPIO_INPUT_VAL(s0) # load input bits
        li t2, GPIO_PUSHBUTTON_S1 # load pushbutton 1 input bit mask
        and t1, t1, t2 # check if pushbutton 1 pressed
		jal Delay # delay for the 0.1ms resolution
		addi s1, s1, 0x1 # increment timer counter
		bne t1, zero, polling # if pushbutton 1 not pressed (meaning t1 is 1, remember it's active low) go back to loop, else continue
		 
    sw zero, GPIO_OUTPUT_VAL(s0) # turn led6 off
		
	addi s1, s1, -0x2 # offset, since even an instant press takes about 2 * 0.1ms
	
	li a0, 0xF42400 # delay subroutine count for a 2s delay

	display_timer: # display record timer value
		li t2, 0x3 # first 2 leds mask
		and t2, t2, s1 # isolate first 2 leds
		slli t2, t2, 0xA # shift 10 bits left to match position of output bits
        lw t3, GPIO_OUTPUT_VAL(s0) # load led output bits
		or t2, t2, t3 # change output bits
		sw t2, GPIO_OUTPUT_VAL(s0) # write to led output

		li t2, 0xFC # last 6 leds mask
		and t2, t2, s1 # isolate last 6 leds
		slli t2, t2, 0x10 # shift 16 bits left to match position of output bits
        lw t3, GPIO_OUTPUT_VAL(s0) # load led output bits
		or t2, t2, t3 # change output bits
		sw t2, GPIO_OUTPUT_VAL(s0) # write to led output
		
		srl s1, s1, 0x8 # shift 8 bits right to get next 8 bits of timer

		jal Delay # 2 second delay during each 8 bit display of timer

        sw zero, GPIO_OUTPUT_VAL(s0) # turn off all leds at an instant to prepare for next led display
		
		bne s1, zero, display_timer # keep displaying 8 bits if timer is not 0, else continue
		
	li a0, 0x2625A00 # delay subroutine count for a 5s delay
	jal Delay
	
	j Task_2 # repeat reflex meter

# -------------------------Pseudo-Random Number Generator------------------------------
# Register a7 will hold the generated random number
# You may read this register anywhere in your program.
# Important: Only this subroutine should write to a7.

    # --------------------------------Use the Stack Properly if needed---------------------
RandomNum:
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
    ret                             # Return from subroutine

# ---------------------------- DELAY ROUTINES -----------------------
# Create as much as you need.
Delay:
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly if needed---------------------
    # -----------------Refer to the lab manual for more detail about stack-----------------
	add t0, zero, zero             	# Set loop counter to 0
	loop1:                          # Initialises loop                       
		addi t0, t0, 0x1            # Increments counter
		bne t0, a0, loop1           # If counter hasn't reached max value (specified in the argument a0), loop back
	ret

End:
    .end
	
# Questions:

# a) The PRNG generates a 16-bit unsigned number: 0 <= a7 <= 0xFFFF = 65535.
# After moving the value of a7 to a0, a0 is shifted log2(64000000/(2^16)) = 10 bits left.
# Therefore, min scaled value = 0 and max scaled value = 65535 * 2^10 = 67107840.
# After adding a 0xF42400 = 16000000 offset to a0, min scaled value = 16000000 and max scaled value = 67107840 + 16000000 = 83107840.
# For the delay to be 10 seconds, a0 should be 10 * 8000000 = 80000000.
# The absolute error % is |83107840 - 80000000| / 80000000 which is about 3.88% < 5%.

# b) Note that each count represents 0.1 ms = 1 × 10^-4 seconds.
# i) 8 bits: max time = (2^8 - 1) × 0.1 ms = 25.6 ms.
# ii) 16 bits: max time = (2^16 − 1) × 0.1 ms = 6.55 seconds.
# iii) 24 bits: max time = (2^24 - 1) × 0.1 ms = 27.96 minutes.
# iv) 32 bits: max time = (2^32 - 1) × 0.1 ms = 119.3 hours.

# c) Since typical human reaction time is ~200ms, 16 bits is best as it provides sufficient range, good resolution.