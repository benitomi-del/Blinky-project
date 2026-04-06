.syntax unified          @ tell the assembler to use unified ARM/Thumb syntax
.cpu cortex-m4           @target the Cortex-M4 CPU
.fpu softvfp             @software floating point
.thumb                   @ generate Thumb instructions

.global Main                 @Makes Main visible to the linker as the entry point.
#include "definitions.S"       @(adds the constants, so we dont have numbers everywhere. EJ: GPIOE_BASE es 0x48001000)


.section .text               @code goes into the .text (code) section.
.type Main, %function

@ Game CONSTANTS
.equ BLUE_LED_PIN,   8    @ LD4 is on GPIOE pin 8 (Blue)
.equ RED_LED_PIN,    9    @ LD3 is on GPIOE pin 9 (Red)
.equ BUTTON_PIN,     0    @ User button on PA0
 



@ MAIN SUBROUTINE
Main:
  PUSH    {R4-R5,LR}              @ Save all registers we'll use

 @COPY AND PASTE EACH TIME WE WANT TO ENABLE GPIO
  @ Enable GPIO port E by enabling its clock
  LDR     R4, =RCC_AHBENR
  LDR     R5, [R4]
  ORR     R5, R5, #(0b1 << RCC_AHBENR_GPIOEEN_BIT)   @ GPIOE for LEDs
  ORR     R5, #(0b1 << RCC_AHBENR_GPIOAEN_BIT)      @ GPIOA for button
  STR     R5, [R4]



  @ Configure LED pins as outputs
  LDR     R4, =GPIOE_MODER
  LDR     R5, [R4]
  @ LED4
  BIC     R5, #(0b11 << (LED_BLUE*2))           @clear 2 bits for pin 8
  ORR     R5, #(0b01 << (LED_BLUE*2))           @set to 01
  @LED3
  BIC     R5, #(0b11 << (LED_RED*2))             @ Clear 2 bits for pin 9,  19:18 (since 9*2 = 18)
  ORR     R5, #(0b01 << (LED_RED*2))         @ Set to 01 (General purpose output mode)
  STR     R5, [R4]
  



  @ game sobroutine, calls the sobroutines below
  @SUBROUTINES THAT ARE CALLED IN THE GAME LOOP THAT LOOOPS FOREVER
GameLoop:
  BL      show_blue_led      @ Show blue LED (safe)
  BL      delay_1sec        @wait 1 sec
  BL      show_red_led       @ Show red LED (danger)
  BL      check_button       @ Check if button pressed
  CMP     R0, #1
  BEQ     you_lose            @if (R0 ==1), player pressed duroing danger (loses)
  BL      delay_1sec         @ wait 1 sec again
B       GameLoop             @loop forever to the game subroutine

you_lose:
  BL      flash_red_loss      @subroutine called when u lose
B       GameLoop           @loops again to the begining of the game subroutime

End_Main:
  POP     {R4-R5, PC}                @ store usedd registers



@ Turns on blue LED, turns off red LED,   BIC=turn off,    ORR= turn on
show_blue_led:
  PUSH    {R4, R5, LR}      @save registers
  LDR     R4, =GPIOE_ODR    @ODR- output data register
  LDR     R5, [R4]
  BIC     R5, #(0b1 << LED_RED)     @ Turn off red
  ORR     R5, #(0b1 << LED_BLUE)    @ Turn on blue
  STR     R5, [R4]                 @write output data register
  POP     {R4, R5, PC}                @store registers

@ Turns on red LED, turns off blue LED  (same but all the way around)
show_red_led:
  PUSH    {R4, R5, LR}
  LDR     R4, =GPIOE_ODR
  LDR     R5, [R4]
  BIC     R5, #(0b1 << LED_BLUE)    @ Turn off blue
  ORR     R5, #(0b1 << LED_RED)     @ Turn on red
  STR     R5, [R4]
  POP     {R4,R5,PC}

@ Turns off all LEDs
turn_off_all_leds:
  PUSH    {R4, R5, LR}
  LDR     R4, =GPIOE_ODR
  LDR     R5, [R4]
  BIC     R5, #(0b1 << LED_BLUE)      @ clear bits
  BIC     R5, #(0b1 << LED_RED)        @ clear bits, both LEDs off
  STR     R5, [R4]
  POP     {R4, R5, PC}





@ Checks if button is pressed
@ Returns: R0 = 1 if pressed, 0 if not pressed
check_button:
  PUSH    {LR}
  LDR     R4, =GPIOA_IDR    @ Load address of Input Data Register
  LDR     R5, [R4]                  @ Read all pin states
  LSRS    R5, R5, #BUTTON_PIN           @ Shift right by 0 (pin 0),    bit 0  =LSB
  AND     R0, R5, #1        @ Isolate just that bit,  R0 = 1 if pressed, 0 if not
  POP     {PC}











@ Flashes red LED to show you lost
flash_red_loss:
  PUSH    {R4-R6, LR}

  MOV     R6, #5            @ Flash 5 times
@ CALL SUBROUTINES THAT ARE CREATED BELOW
flash_loop:
  BL      show_red_led
  BL      delay_200ms
  BL      turn_off_all_leds
  BL      delay_200ms
  SUBS    R6, R6, #1     @decrement counter, set flags
  BNE     flash_loop      @ Loop if not zero
  POP     {R4-R6, PC}





@ Simple delay loops (adjust numbers for timing)
delay_200ms:
  PUSH    {R5, LR}
  LDR     R5, =1600000      @ 200ms at 8MHz
delay_loop1:
  SUBS    R5, R5, #1
  BNE     delay_loop1
  POP     {R5, PC}


delay_1sec:
  PUSH    {R5, LR}
  LDR     R5, =8000000      @ 1 second at 8MHz
delay_loop2:
  SUBS    R5, R5, #1
  BNE     delay_loop2
  POP     {R5, PC}

.end