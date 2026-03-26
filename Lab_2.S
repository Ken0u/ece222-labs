# ------------------------------------------------------------------
# Student Information
# ------------------------------------------------------------------
# Lab number            : 2
# Group number          : 127
# Section number        : 208
# Student-1 name        : Aidan Ko
# Student-2 name        : Ken Ou
# ------------------------------------------------------------------
# -------------- YOUR CODE MUST BE WELL COMMENTED ------------------
# -------------- YOU MAY REMOVE UNNECESSARY COMMENTS ---------------
# ------------------------------------------------------------------


# ---------------------------- DATA SECTION -------------------------
.section .rodata          # Read-only data section for constants / lookup tables
.align 2                  # Align to 4-byte boundary (2^2 = 4)

# Input string (Message) to be sent / converted to Morse code
InputLUT:
    .asciz "AKKOF"        # Null-terminated string

# Morse Code Look-Up Table
# Each character is mapped to a 16-bit pattern for the Morse LED display
.align 2
MorseLUT:
    .half 0x17, 0x1D5, 0x75D, 0x75       # A, B, C, D
    .half 0x1, 0x15D, 0x1DD, 0x55        # E, F, G, H
    .half 0x5, 0x1777, 0x1D7, 0x175      # I, J, K, L
    .half 0x77, 0x1D, 0x777, 0x5DD       # M, N, O, P
    .half 0x1DD7, 0x5D, 0x15, 0x7        # Q, R, S, T
    .half 0x57, 0x157, 0x177, 0x757      # U, V, W, X
    .half 0x1D77, 0x775                  # Y, Z


# ---------------------------- CODE SECTION -------------------------
.section .text                               # Begin code section
.globl _start                                # Entry point
.align  2                                    # Align to 4-byte boundary

_start:
    # GPIO Control Registers Memory Mapping
    # Refer to lab manual or SiFive FE310-G002 Manual v1p5
    .equ GPIO_BASE_CTRL_ADDR,   0x10012000      # Base address for GPIO control registers
    .equ GPIO_OUTPUT_EN,        0x08            # Offset to enable GPIO outputs
    .equ GPIO_OUTPUT_VAL,       0x0C            # Offset to write GPIO outputs

    # LED Pin Masks
    .equ GPIO_7SEGLED_PINS, 0x0000023F          # Seven Segment LED Display Pins (7)
    .equ GPIO_LEDBAR_PINS,  0x00FC0C00          # LED Bar Pins (8)
    .equ GPIO_ALL_LED_PINS, 0x00FC3E3F          # All LED Pins (15)
    .equ GPIO_LEDBAR_LED_7, 0x00800000          # LEDBAR LED7 (Bit 23)

    # Initialize GPIO outputs
    # -----------------------------write the instructions here-----------------------------
    li s0, GPIO_BASE_CTRL_ADDR # Load base GPIO address (s0 will always hold base GPIO address)
    li t0, GPIO_LEDBAR_PINS # Load bits for all LEDBARs
    sw t0, GPIO_OUTPUT_EN(s0) # Enable output for all LEDBARs

    # Turn off all LEDs
    # -----------------------------write the instructions here-----------------------------
    sw zero, GPIO_OUTPUT_VAL(s0) # Make all GPIO outputs off

# ---------------------------- MAIN LOOP -----------------------------
# Initialize pointer and start processing each character of the input string
InputPointer:
    la s1, InputLUT                             # Load address of input string into s1

# Process each character in the input string
NextChar:
    lbu a0, 0(s1)                               # Load next character into a0 (unsigned)
    addi s1, s1, 1                              # Increment pointer to next character
    snez a1, a0                                 # Set a1 = 1 if a0 != 0 (not null)
    bnez a1, CHAR2MORSE                         # If character valid, convert to Morse
    jal Delay                                   # If null terminator reached, wait 2 extra sec
    jal Delay
    jal Delay
    jal Delay
    j InputPointer                              # Restart from first character

# ---------------------------- SUBROUTINES ---------------------------
# Converts an ASCII uppercase letter (A-Z) into its Morse pattern and Flash the LED according to the pattern
CHAR2MORSE:
    # --------------Optional: You may separate the logic into two subroutines:-------------
    # ------------------1. CHAR2MORSE: Lookup Morse pattern from ASCII---------------------
    # ------------------2. PROCESSCHAR: Flash the LED according to the pattern-------------
    # -----------------------------write the instructions here-----------------------------

    # Input: a0 = ASCII character. Store Output in a1 = Morse code pattern
    # Index into MorseLUT must be by steps of 2 bytes 
    # Example layout in MorseLUT:
    # 0000 0000 | 0000 0000 | 0000 0000 | 0000 0000 
    #       B (2 Bytes)     |        A (2 bytes)
	la t0, MorseLUT # Lookup Morse code for character
	addi a0, a0, -0x41 # Convert ASCII ('A' = 0x41) to index 0–25
	slli a0, a0, 0x1 # Multiply index by 2 (each entry is 2 bytes)
	add a0, a0, t0 # a0 = address of Morse pattern
	lhu a1, 0(a0) # Load Morse pattern into a1
	lui s2, 0x80000 # s2 will hold a mask with only the MSB set (used to scan Morse bits), so s2 = 0x80000000
	
	clear_leading_zero: # Clear leading zeros
		slli a1, a1, 0x1 # Shift pattern left
		and t2, a1, s2 # Check MSB
		beq t2, zero, clear_leading_zero # Loop until MSB is 1
	
	led_output: # Output morse code to led
		bne t2, zero, leading_one # If bit = 1, LED ON
		jal LED_OFF # If bit = 0, LED OFF
		j after
		
		leading_one:
            addi sp, sp, -4 # Push (the stack is not really needed for this project, but it's here just to show stack usage)
            sw t2, 0(sp)

			jal LED_ON # Turn LED ON

            lw t2, 0(sp) # Pop
            addi sp, sp, 4
		
		after:
			slli a1, a1, 0x1 # Move to next dot
			and t2, a1, s2 # Update MSB test
			jal Delay # 0.5s delay to represent duration of a dot.
			bne a1, zero, led_output # Continue until pattern exhausted (a1 = 0)
	
	jal LED_OFF # Ensure LED is off after processing a character
	
	jal Delay # Wait 1.5s (inter-character gap)
    jal Delay
	jal Delay
	
	j NextChar # Process next character

# ---------------------------- LED CONTROL ---------------------------
# Turn On LED7
LED_ON:
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly-------------------------------
    # -----------------Refer to the lab manual for more detail about stack-----------------
    li t2, GPIO_LEDBAR_LED_7 # Bit mask for LED7
    sw t2, GPIO_OUTPUT_VAL(s0) # Write to GPIO output register
    ret

# Turn LED7 off
LED_OFF:
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly-------------------------------
    # -----------------Refer to the lab manual for more detail about stack-----------------
    sw zero, GPIO_OUTPUT_VAL(s0) # Ensure all LEDs (including LED7) are turned off
    ret

# ---------------------------- DELAY ROUTINES -----------------------
# You can implement three separate subroutines for 0.5s, 1.5s, and 3.5s delays
# Or use a single 0.5s Delay and call it multiple times as required
Delay:
    # -----------------------------write the instructions here-----------------------------
    # --------------------------------Use the Stack Properly-------------------------------
    # -----------------Refer to the lab manual for more detail about stack-----------------
    addi sp, sp, -4 # Push (again, stack not really needed, but it's included anyway for demonstration purposes)
    sw s0, 0(sp)

    add s0, zero, zero             	# Set loop counter to 0
    li t1, 0x003D0900               # Set max counter value to 4,000,000 (0.5 seconds)
    loop1:                          # Initialises loop                       
        addi s0, s0, 0x1            # Increments counter
        bne s0, t1, loop1           # If counter hasn't reached max value yet, loop back
    
    lw s0, 0(sp) # Pop
    addi sp, sp, 4
    
    ret

End:
    .end

# Prelab:
# word: "AKKOF"
# A index = 0x41 - 0x41 = 0x0, morse code is 10111
# K index = 0x4B - 0x41 = 0xA, morse code is 111010111
# K index = 0x4B - 0x41 = 0xA, morse code is 111010111
# O index = 0x4F - 0x41 = 0xE, morse code is 11101110111
# F index = 0x46 - 0x41 = 0x5, morse code is 101011101
# final morse code translation: 10111_000_111010111_000_111010111_000_11101110111_101011101_0000