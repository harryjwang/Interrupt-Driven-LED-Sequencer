;*-------------------------------------------------------------------
;* Name:    	lab_4_program.s 
;* Purpose: 	A sample style for lab-4
;* Term:		Winter 2013
;*-------------------------------------------------------------------
				THUMB 								; Declare THUMB instruction set 
				AREA 	My_code, CODE, READONLY 	; 
				EXPORT 		__MAIN 					; Label __MAIN is used externally 
                                EXPORT          EINT3_IRQHandler
				ENTRY 

__MAIN

; The following lines are similar to previous labs.
; They just turn off all LEDs 
				LDR			R10, =LED_BASE_ADR		; R10 is a  pointer to the base address for the LEDs
				MOV 		R3, #0xB0000000		; Turn off three LEDs on port 1  
				STR 		R3, [r10, #0x20]
				MOV 		R3, #0x0000007C
				STR 		R3, [R10, #0x40] 	; Turn off five LEDs on port 2 
				
				
				MOV			R1, #1
				LSL			R2, R1, #21			; want to set 1 to the 21st pin of ISER0
				LSL			R3, R1, #10			; want to set 1 to the 10th pin of IO2IntEnf
				
				
				LDR 		R0, =ISER0
				STR			R2, [R0]			; store a 1 into the 21st pin of ISER0 to allow interrupts
		
				LDR			R0, =IO2IntEnf
				STR			R3, [R0]			; store a 1 into the 10th pin of IO2IntEnf to enable falling edge interrupts
				
				
BLINKING_LOOP
				; This line is very important in your main program
				; Initializes R11 to a 16-bit non-zero value and NOTHING else can write to R11 !!
				MOV			R11, #0xABCD		; Init the random number generator with a non-zero number
 			
				MOV 		R6, #0			; Initialize R6 to be 0
				BL 			RNG  
				; we now have a random number that is stored in R11
				
				BL			LEDS_ON_WITH_DELAY			; Turn all the LEDS ON and run delay for 0.1s -> f = 1/t = 1/0.1s = 10Hz
				BL			LEDS_OFF_WITH_DELAY			; Turn all the LEDS OFF	and run delay for 0.1s -> f= 1/t = 1/0.1s = 10Hz
				
				SUBS		R6, #0						; Subtract R6 (Random Number) by 0 (doesn't affect the value) and set a flag to check if R6 is a valid, greater than 0 number
				
				BEQ 		BLINKING_LOOP				; if R6 is equal to 0 (button not pressed therefore R6 hasn't stored scaled R11 value yet) then you re blink the LEDS continuously
														; if R6 has a non zero value (button was pressed and R11 got scaled into R6) then run the ISR since button pressed
				
				
;*------------------------------------------------------------------- 
; Subroutine RNG ... Generates a pseudo-Random Number in R11 
;*------------------------------------------------------------------- 
; R11 holds a random number as per the Linear feedback shift register (Fibonacci) on WikiPedia
; R11 MUST be initialized to a non-zero 16-bit value at the start of the program
; R11 can be read anywhere in the code but must only be written to by this subroutine
RNG 			STMFD		R13!,{R1-R3, R14} 	; Random Number Generator 
				AND			R1, R11, #0x8000
				AND			R2, R11, #0x2000
				LSL			R2, #2
				EOR			R3, R1, R2
				AND			R1, R11, #0x1000
				LSL			R1, #3
				EOR			R3, R3, R1
				AND			R1, R11, #0x0400
				LSL			R1, #5
				EOR			R3, R3, R1			; The new bit to go into the LSB is present
				LSR			R3, #15
				LSL			R11, #1
				ORR			R11, R11, R3
				LDMFD		R13!,{R1-R3, R15}
				
				; RESULT -> STORES A RANDOM NUMBER IN R11

;*------------------------------------------------------------------
;  LED_ON and LED_OFF subroutines -> turns ALL LEDS ON AND OFF
;*------------------------------------------------------------------

LEDS_ON_WITH_DELAY		STMFD		R13!, {R3 - R4, R14}

						MOV			R3, #0xB0000000			; Set R3 to the value that needs to be passed into FIO1SET in order to turn on all of the LEDS in port 1
								
						LDR			R4, =FIO1SET			; pass the address of FIO1SET (setting PORT1 LEDS) into R4
						STR			R3, [R4]				; turn on leds in port1 by passing R3 into FIO1SET
								
						MOV			R3, #0x0000007C			; set the value that you need to pass to port2 into R3
						
						LDR			R4, =FIO2SET			; pass the address of FIO2SET (setting PORT2 LEDS) into R4
						STR			R3, [R4]				; turn on leds in port2 by passing R3 into FIO2SET
						
						MOV 		R0, #1000				; set the delay length of the delay in between blinks of the leds to 1000 (in R1) -> Represents 0.1s delay (f = 10Hz)
						BL			DELAY					; run delay for 0.1s
						
						LDMFD		R13!, {R3 - R4, R15}
						

LEDS_OFF_WITH_DELAY		STMFD 		R13!, {R3, R4, R10, R14}

						MOVT 		R3, #0xFFFF				; Set R3 register to all 1's in 4 most significant bits (corresponds to PORT 1 CLR register)
						LDR 		R4, =FIO1CLR			; Set the address of FIO1CLR to R4
						STR 		R3, [R4]				; store the value of 1's in the most significant 4 bits into FIO1CLR to turn off LEDS in port 1

						RBIT		R3, R3					; Reverse the bits of R3 to have 1's in the 4 least significant bits (corresponds to PORT2 CLR register)
						LDR			R4, =FIO2CLR			; Set the address of FIO2CLR to R4
						STR			R3, [R4]				; store the value of 1's in least significant 4 bits into FIO2CLR to turn off LEDS in port 2
						
						MOV			R0, #1000				; Set the delay detween turning LEDS ON and OFF to be 0.1s -> 10Hz
						BL			DELAY					; Run the delay

						LDMFD 		R13!, {R3, R4, R10, R15}


;*------------------------------------------------------------------- 
; Subroutine DELAY ... Causes a delay of 100ms * R0 times
;*------------------------------------------------------------------- 
; 		aim for better than 10% accuracy
DELAY			STMFD		R13!,{R2, R14}
		
				TEQ			R0, #0	`						; Check that R0 is a non zero value
				BEQ			exitDelay						; if R0 (delay count) is 0 then don't run the delay and exit it
		
				MOV 		R2, #0x85						; Set the amount of cycles the delay has to take to experience a 0.1 ms delay
															; *NOTE* 1000 in R2 -> 0.1ms * 1000 cycles = 0.1s
															; *NOTE* 10000 in R2 -> 0.1ms * 10000 cycles = 1s
				MUL			R2, R0							; Multipley the number of cycles of the delay we want (0.1ms * num of cycles)
				
DECREMENT		
				SUBS		R2, #1							; Decrement the total delay time by 1 bit every time you run the delay loop
				BNE			DECREMENT						; if the value of the total delay isn't equal to 0, redecrement the loop
															; once the value of the total delay is 0, then exit the delay and go to the next delay loop
exitDelay		LDMFD		R13!,{R2, R15}


;*------------------------------------------------------------------
; SUBROUTINE -> DisplayNum that is in R2
;*------------------------------------------------------------------

DISPLAY_DELAY	STMFD 		R13!, {R1, R3 - R5, R14}

				LDR			R5, =FIO1PIN					; pass the address of FIO1PIN to R5
				MOV			R1, R6							; Move the value of R6 (scaled random number) into R1 (temp storage)	
				LSR			R1, #5							; shift the value right to get the 3 left most bits	
				RBIT		R1, R1							; Reverse the bits of R1
				MOV			R3, R1							; Store that value in R3
				LSR			R1, #1							; Left shift the original register right by one
				ORR			R4, R1, R3						; OR the original and changed register (gets the registers that correspond to port 1 to have values)
				STR			R4, [R5]						; store that value into R5 (FIO1PIN)
				
				LDR			R5, =FIO2PIN					; store the FIO2PIN into R5
				MOV			R1, R6							; temp storage of the scaled R6 value into R1
				RBIT		R1, R1							; reverse the bits of R1
				LSR			R1, #25							; shift the reversed value by 25 to the right in order to get it to the pins that correspond to port 2 pins1
				STR			R1, [R5]						; store the value we got into FIO2PIN

				MOV			R0, #10000						; set the delay after displaying the number to 10,000 -> 1s delay
				BL			DELAY							; run the delay
				
				LDMFD		R13!, {R1, R3 - R5, R15}


; The Interrupt Service Routine MUST be in the startup file for simulation 
;   to work correctly.  Add it where there is the label "EINT3_IRQHandler
;
;*------------------------------------------------------------------- 
; Interrupt Service Routine (ISR) for EINT3_IRQHandler 
;*------------------------------------------------------------------- 
; This ISR handles the interrupt triggered when the INT0 push-button is pressed 
; with the assumption that the interrupt activation is done in the main program
EINT3_IRQHandler 	STMFD 		R13!, {R1, R5 - R6, R14}; Use this command if you need it  		-> RUN EINT3_IRQHandler if the button is pressed

					MOV 		R6, R11						; store the random number into R6

SCALE_RANDOM_NUM					
					MOV 		R5, #5						; store the vlaue of 5 into R5
					SDIV		R6, R6, R5					; divide the value of R6 (random number from R11) by 5
					MUL			R6, R6, R5					; multiply by 5 to get the closest increment of 5 to the original value
					SUB			R6, R11, R6					; subtract the original vlaue by the closest increment of 5 to that value -> essentially gives the random value mod 5 and
															; returns a value from 0 - 4
					
					MOV			R5, #1						; store value of 1 into R5
					ADD			R6, R6, R5					; add 1 to the mod value to change the range from 0-4 to 1-5
							
					MOV			R5, #50						; store the value of 50 into R5 for the next step
					MUL			R6, R6, R5					; multiply the value (between 1-5 right now) by 50 to change the range to 50-250
					
DELAY_FLASH					
					BL			LEDS_OFF_WITH_DELAY			; once the vlaue is scaled turn off all the leds
					BL			DISPLAY_DELAY				; display the number (pass R6 into the display_delay subroutine)
					
					SUBS		R6, #10						; subtract the value of the scaled random num (R6) by 10
					
					MOV			R1, #1 << 31				; store the value of 1 in the most significant bit into R1
					TST			R1, R6						; TST R6 with a 1 in the MSB to check whether it's 1 (signed negative) or 0 (signed positive)
					
					BEQ			DELAY_FLASH					; if the value of the MSB bit of R6 is equal to 0 (signed positive) then rerun the delay_flash loop to flash decremented R6 value
															; if the value of the MSB bit of R6 is equal to 0 (signed negative) then you don't want to run the loop again and the ISR goes to next step
RESET_INTERRUPT
					BL 			LEDS_OFF_WITH_DELAY			; once you find that R6 is a negative value, then you turn off the LEDS
					BL			BLINKING_LOOP				; then, return the loop back to the flashing loop function to blink the leds continuously until INT0 button gets pressed again
						
					LDMFD 		 R13!, {R1, R5 - R6, R15}			; Use this command if you used STMFD (otherwise use BX LR) 


;*-------------------------------------------------------------------
; Below is a list of useful registers with their respective memory addresses.
;*------------------------------------------------------------------- 
LED_BASE_ADR	EQU 	0x2009c000 		; Base address of the memory that controls the LEDs 
PINSEL3			EQU 	0x4002C00C 		; Pin Select Register 3 for P1[31:16]
PINSEL4			EQU 	0x4002C010 		; Pin Select Register 4 for P2[15:0]
FIO1DIR			EQU		0x2009C020 		; Fast Input Output Direction Register for Port 1 
FIO2DIR			EQU		0x2009C040 		; Fast Input Output Direction Register for Port 2 
FIO1SET			EQU		0x2009C038 		; Fast Input Output Set Register for Port 1 
FIO2SET			EQU		0x2009C058 		; Fast Input Output Set Register for Port 2 
FIO1CLR			EQU		0x2009C03C 		; Fast Input Output Clear Register for Port 1 
FIO2CLR			EQU		0x2009C05C 		; Fast Input Output Clear Register for Port 2 
IO2IntEnf		EQU		0x400280B4		; GPIO Interrupt Enable for port 2 Falling Edge 
ISER0			EQU		0xE000E100		; Interrupt Set-Enable Register 0 
FIO2PIN         EQU     0x2009c054
FIO1PIN         EQU     0x2009c034

				ALIGN 

				END 
