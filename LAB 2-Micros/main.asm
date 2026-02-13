;***************************************************************************************************************
; Universidad del Valle de Guatemala
; IE2023: Programacion de Microcontroladores
; Test.asm
; Author : Kevin Carrillo
; LAB2-Micros.asm
; Hardware: ATMega328P
; Created: 8/02/2026 21:00:22
; PRELAB: Diseñado e implementado para un contador binario de 4 bits en el que cada incremento se
; realizará cada 100ms, utilizando el Timer0.
;***************************************************************************************************************
; ENCABEZADO
;************************************************************
; LABORATORIO – CONTADOR HEXADECIMAL CON CONTROL DE PERIODO
; FUNCIONAMIENTO:
; - DISPLAY (D0–D6) MUESTRA VALOR HEXADECIMAL (0–F)
; - BOTONES A0 Y A1 INCREMENTAN Y DECREMENTAN EL VALOR
; - TIMER0 GENERA BASE DE 100 ms
; - CADA 1 SEGUNDO SE INCREMENTA UN CONTADOR AUTOMATICO
; - LOS LEDS (D8–D11) MUESTRAN EL CONTADOR EN BINARIO
; - CUANDO CONTADOR == VALOR DISPLAY:
;       * SE REINICIA CONTADOR
;       * SE CAMBIA ESTADO DE LA ALARMA (A3)
; - SI VALOR DISPLAY = 0 ? ALARMA PERMANECE APAGADA
;************************************************************

.INCLUDE "M328PDEF.INC"

;************************************************************
; DEFINICION DE REGISTROS
;************************************************************
.DEF TEMP        = R16
.DEF COUNTER     = R17      ; CONTADOR AUTOMATICO
.DEF OVERFLOWS   = R18
.DEF DISPLAY_VAL = R19      ; VALOR SELECCIONADO EN DISPLAY
.DEF CICLOS100MS = R20

;************************************************************
; VECTOR DE RESET
;************************************************************
.CSEG
.ORG 0X0000
    RJMP START

;************************************************************
; TABLA HEXADECIMAL PARA DISPLAY 7 SEGMENTOS (CATODO COMUN)
; BIT0=A, BIT1=B, ..., BIT6=G
;************************************************************
TABLE7SEG:
    .DB 0X3F,0X06,0X5B,0X4F
    .DB 0X66,0X6D,0X7D,0X07
    .DB 0X7F,0X6F,0X77,0X7C
    .DB 0X39,0X5E,0X79,0X71

;************************************************************
; INICIO DEL PROGRAMA
;************************************************************
START:

;*************** CONFIGURACION DEL STACK ********************
    LDI TEMP, HIGH(RAMEND)
    OUT SPH, TEMP
    LDI TEMP, LOW(RAMEND)
    OUT SPL, TEMP

;*************** DESACTIVAR USART (LIBERAR D0 Y D1) *********
    LDI TEMP, 0X00
    STS UCSR0B, TEMP

;*************** CONFIGURAR DISPLAY (PORTD D0–D6) ************
    LDI TEMP, 0B01111111
    OUT DDRD, TEMP

;*************** CONFIGURAR LEDS BINARIOS (D8–D11) ***********
    LDI TEMP, 0B00001111
    OUT DDRB, TEMP

;*************** CONFIGURAR ALARMA EN A3 (PC3) ***************
    SBI DDRC, PC3
    CBI PORTC, PC3

;*************** CONFIGURAR BOTONES A0 Y A1 ******************
    LDI TEMP, 0B00000000
    OUT DDRC, TEMP

    LDI TEMP, 0B00000011
    OUT PORTC, TEMP      ; ACTIVAR PULL-UP INTERNO EN PC0 Y PC1

;*************** CONFIGURAR TIMER0 ***************************
; PRESCALER 1024 ? BASE DE TIEMPO
    LDI TEMP, (1<<CS02)|(1<<CS00)
    OUT TCCR0B, TEMP

;*************** INICIALIZACION DE VARIABLES *****************
    CLR COUNTER
    CLR DISPLAY_VAL
    CLR CICLOS100MS

    RCALL MOSTRAR_DISPLAY

;************************************************************
; BUCLE PRINCIPAL
;************************************************************
MAIN_LOOP:

;*************** MOSTRAR CONTADOR EN BINARIO ****************
    MOV TEMP, COUNTER
    ANDI TEMP, 0X0F
    OUT PORTB, TEMP

;*************** BOTON INCREMENTAR (A0) *********************
    SBIS PINC,0
    RCALL INCREMENTAR

;*************** BOTON DECREMENTAR (A1) *********************
    SBIS PINC,1
    RCALL DECREMENTAR

;*************** ESPERAR 100 ms ******************************
    RCALL DELAY_100MS

    INC CICLOS100MS
    CPI CICLOS100MS, 10
    BRNE MAIN_LOOP

;*************** HA PASADO 1 SEGUNDO *************************
    CLR CICLOS100MS

; SI DISPLAY = 0 ? NO ACTIVAR ALARMA
    TST DISPLAY_VAL
    BREQ MAIN_LOOP

;*************** COMPARACION *********************************
    CP COUNTER, DISPLAY_VAL
    BRLO INCREMENTAR_COUNTER

; SI SE ALCANZA EL LIMITE
    CLR COUNTER
    SBI PINC, PC3        ; TOGGLE DE ALARMA
    RJMP MAIN_LOOP

INCREMENTAR_COUNTER:
    INC COUNTER
    RJMP MAIN_LOOP

;************************************************************
; SUBRUTINA: INCREMENTAR DISPLAY
;************************************************************
INCREMENTAR:
    INC DISPLAY_VAL
    ANDI DISPLAY_VAL,0X0F

    CLR COUNTER
    CLR CICLOS100MS
    CBI PORTC, PC3

    RCALL MOSTRAR_DISPLAY
    RCALL ANTIRREBOTE

ESPERA_INC:
    SBIS PINC,0
    RJMP ESPERA_INC
    RCALL ANTIRREBOTE
    RET

;************************************************************
; SUBRUTINA: DECREMENTAR DISPLAY
;************************************************************
DECREMENTAR:
    DEC DISPLAY_VAL
    ANDI DISPLAY_VAL,0X0F

    CLR COUNTER
    CLR CICLOS100MS
    CBI PORTC, PC3

    RCALL MOSTRAR_DISPLAY
    RCALL ANTIRREBOTE

ESPERA_DEC:
    SBIS PINC,1
    RJMP ESPERA_DEC
    RCALL ANTIRREBOTE
    RET

;************************************************************
; SUBRUTINA: MOSTRAR EN DISPLAY
;************************************************************
MOSTRAR_DISPLAY:
    LDI ZH, HIGH(TABLE7SEG<<1)
    LDI ZL, LOW(TABLE7SEG<<1)
    ADD ZL, DISPLAY_VAL
    CLR TEMP
    ADC ZH, TEMP
    LPM TEMP, Z
    OUT PORTD, TEMP
    RET

;************************************************************
; SUBRUTINA: DELAY 100 ms (USANDO TIMER0)
;************************************************************
DELAY_100MS:
    LDI OVERFLOWS, 6

ESPERA_OV:
    IN TEMP, TIFR0
    SBRS TEMP, TOV0
    RJMP ESPERA_OV

    LDI TEMP,(1<<TOV0)
    OUT TIFR0,TEMP

    DEC OVERFLOWS
    BRNE ESPERA_OV
    RET

;************************************************************
; SUBRUTINA: ANTIRREBOTE
;************************************************************
ANTIRREBOTE:
    LDI R30,255
    LDI R31,100

DELAY1:
    DEC R30
    BRNE DELAY1
    DEC R31
    BRNE DELAY1
    RET
