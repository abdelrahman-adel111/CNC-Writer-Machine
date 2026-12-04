
_interrupt:
	MOVWF      R15+0
	SWAPF      STATUS+0, 0
	CLRF       STATUS+0
	MOVWF      ___saveSTATUS+0
	MOVF       PCLATH+0, 0
	MOVWF      ___savePCLATH+0
	CLRF       PCLATH+0

;MyProject-c-2.c,36 :: 		void interrupt() {
;MyProject-c-2.c,39 :: 		if (PIR1.TMR1IF) {
	BTFSS      PIR1+0, 0
	GOTO       L_interrupt0
;MyProject-c-2.c,40 :: 		PIR1.TMR1IF = 0;
	BCF        PIR1+0, 0
;MyProject-c-2.c,42 :: 		if (servo_high) {
	MOVF       _servo_high+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_interrupt1
;MyProject-c-2.c,43 :: 		SERVO = 0;
	BCF        PORTC+0, 2
;MyProject-c-2.c,44 :: 		servo_high = 0;
	CLRF       _servo_high+0
;MyProject-c-2.c,45 :: 		t = 65535U - (SERVO_PERIOD - pen_ticks);
	MOVF       _pen_ticks+0, 0
	SUBLW      96
	MOVWF      R0+0
	MOVF       _pen_ticks+1, 0
	BTFSS      STATUS+0, 0
	ADDLW      1
	SUBLW      234
	MOVWF      R0+1
	MOVF       R0+0, 0
	SUBLW      255
	MOVWF      R3+0
	MOVF       R0+1, 0
	BTFSS      STATUS+0, 0
	ADDLW      1
	SUBLW      255
	MOVWF      R3+1
;MyProject-c-2.c,46 :: 		}
	GOTO       L_interrupt2
L_interrupt1:
;MyProject-c-2.c,48 :: 		SERVO = 1;
	BSF        PORTC+0, 2
;MyProject-c-2.c,49 :: 		servo_high = 1;
	MOVLW      1
	MOVWF      _servo_high+0
;MyProject-c-2.c,50 :: 		t = 65535U - pen_ticks;
	MOVF       _pen_ticks+0, 0
	SUBLW      255
	MOVWF      R3+0
	MOVF       _pen_ticks+1, 0
	BTFSS      STATUS+0, 0
	ADDLW      1
	SUBLW      255
	MOVWF      R3+1
;MyProject-c-2.c,51 :: 		}
L_interrupt2:
;MyProject-c-2.c,53 :: 		TMR1H = t >> 8;
	MOVF       R3+1, 0
	MOVWF      R0+0
	CLRF       R0+1
	MOVF       R0+0, 0
	MOVWF      TMR1H+0
;MyProject-c-2.c,54 :: 		TMR1L = t;
	MOVF       R3+0, 0
	MOVWF      TMR1L+0
;MyProject-c-2.c,55 :: 		}
L_interrupt0:
;MyProject-c-2.c,56 :: 		}
L_end_interrupt:
L__interrupt93:
	MOVF       ___savePCLATH+0, 0
	MOVWF      PCLATH+0
	SWAPF      ___saveSTATUS+0, 0
	MOVWF      STATUS+0
	SWAPF      R15+0, 1
	SWAPF      R15+0, 0
	RETFIE
; end of _interrupt

_set_pen:

;MyProject-c-2.c,58 :: 		void set_pen(char down) {
;MyProject-c-2.c,59 :: 		if (down)
	MOVF       FARG_set_pen_down+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_set_pen3
;MyProject-c-2.c,60 :: 		pen_ticks = PEN_DOWN_US * TICKS_PER_US;
	MOVLW      60
	MOVWF      _pen_ticks+0
	MOVLW      15
	MOVWF      _pen_ticks+1
	GOTO       L_set_pen4
L_set_pen3:
;MyProject-c-2.c,62 :: 		pen_ticks = PEN_UP_US * TICKS_PER_US;
	MOVLW      236
	MOVWF      _pen_ticks+0
	MOVLW      19
	MOVWF      _pen_ticks+1
L_set_pen4:
;MyProject-c-2.c,64 :: 		Delay_ms(PEN_SETTLE_MS);
	MOVLW      4
	MOVWF      R11+0
	MOVLW      207
	MOVWF      R12+0
	MOVLW      1
	MOVWF      R13+0
L_set_pen5:
	DECFSZ     R13+0, 1
	GOTO       L_set_pen5
	DECFSZ     R12+0, 1
	GOTO       L_set_pen5
	DECFSZ     R11+0, 1
	GOTO       L_set_pen5
	NOP
	NOP
;MyProject-c-2.c,65 :: 		}
L_end_set_pen:
	RETURN
; end of _set_pen

_pulse:

;MyProject-c-2.c,67 :: 		void pulse(char sx, char sy, unsigned int d) {
;MyProject-c-2.c,70 :: 		if (sx) X_STEP = 1;
	MOVF       FARG_pulse_sx+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_pulse6
	BSF        PORTD+0, 5
L_pulse6:
;MyProject-c-2.c,71 :: 		if (sy) Y_STEP = 1;
	MOVF       FARG_pulse_sy+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_pulse7
	BSF        PORTD+0, 7
L_pulse7:
;MyProject-c-2.c,73 :: 		Delay_us(5);
	MOVLW      4
	MOVWF      R13+0
L_pulse8:
	DECFSZ     R13+0, 1
	GOTO       L_pulse8
	NOP
	NOP
;MyProject-c-2.c,75 :: 		X_STEP = 0;
	BCF        PORTD+0, 5
;MyProject-c-2.c,76 :: 		Y_STEP = 0;
	BCF        PORTD+0, 7
;MyProject-c-2.c,78 :: 		for (i = 0; i < d; i++) {
	CLRF       R1+0
	CLRF       R1+1
L_pulse9:
	MOVF       FARG_pulse_d+1, 0
	SUBWF      R1+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__pulse96
	MOVF       FARG_pulse_d+0, 0
	SUBWF      R1+0, 0
L__pulse96:
	BTFSC      STATUS+0, 0
	GOTO       L_pulse10
;MyProject-c-2.c,79 :: 		Delay_us(1);
	NOP
	NOP
	NOP
;MyProject-c-2.c,78 :: 		for (i = 0; i < d; i++) {
	INCF       R1+0, 1
	BTFSC      STATUS+0, 2
	INCF       R1+1, 1
;MyProject-c-2.c,80 :: 		}
	GOTO       L_pulse9
L_pulse10:
;MyProject-c-2.c,81 :: 		}
L_end_pulse:
	RETURN
; end of _pulse

_move_rel:

;MyProject-c-2.c,83 :: 		void move_rel(int dx, int dy) {
;MyProject-c-2.c,87 :: 		if (dx >= 0) {
	MOVLW      128
	XORWF      FARG_move_rel_dx+1, 0
	MOVWF      R0+0
	MOVLW      128
	SUBWF      R0+0, 0
	BTFSS      STATUS+0, 2
	GOTO       L__move_rel98
	MOVLW      0
	SUBWF      FARG_move_rel_dx+0, 0
L__move_rel98:
	BTFSS      STATUS+0, 0
	GOTO       L_move_rel12
;MyProject-c-2.c,88 :: 		X_DIR = !X_DIR_INVERT;
	BSF        PORTD+0, 4
;MyProject-c-2.c,89 :: 		ax = dx;
	MOVF       FARG_move_rel_dx+0, 0
	MOVWF      move_rel_ax_L0+0
	MOVF       FARG_move_rel_dx+1, 0
	MOVWF      move_rel_ax_L0+1
;MyProject-c-2.c,90 :: 		}
	GOTO       L_move_rel13
L_move_rel12:
;MyProject-c-2.c,92 :: 		X_DIR = X_DIR_INVERT;
	BCF        PORTD+0, 4
;MyProject-c-2.c,93 :: 		ax = -dx;
	MOVF       FARG_move_rel_dx+0, 0
	SUBLW      0
	MOVWF      move_rel_ax_L0+0
	MOVF       FARG_move_rel_dx+1, 0
	BTFSS      STATUS+0, 0
	ADDLW      1
	CLRF       move_rel_ax_L0+1
	SUBWF      move_rel_ax_L0+1, 1
;MyProject-c-2.c,94 :: 		}
L_move_rel13:
;MyProject-c-2.c,96 :: 		if (dy >= 0) {
	MOVLW      128
	XORWF      FARG_move_rel_dy+1, 0
	MOVWF      R0+0
	MOVLW      128
	SUBWF      R0+0, 0
	BTFSS      STATUS+0, 2
	GOTO       L__move_rel99
	MOVLW      0
	SUBWF      FARG_move_rel_dy+0, 0
L__move_rel99:
	BTFSS      STATUS+0, 0
	GOTO       L_move_rel14
;MyProject-c-2.c,97 :: 		Y_DIR = !Y_DIR_INVERT;
	BSF        PORTD+0, 6
;MyProject-c-2.c,98 :: 		ay = dy;
	MOVF       FARG_move_rel_dy+0, 0
	MOVWF      move_rel_ay_L0+0
	MOVF       FARG_move_rel_dy+1, 0
	MOVWF      move_rel_ay_L0+1
;MyProject-c-2.c,99 :: 		}
	GOTO       L_move_rel15
L_move_rel14:
;MyProject-c-2.c,101 :: 		Y_DIR = Y_DIR_INVERT;
	BCF        PORTD+0, 6
;MyProject-c-2.c,102 :: 		ay = -dy;
	MOVF       FARG_move_rel_dy+0, 0
	SUBLW      0
	MOVWF      move_rel_ay_L0+0
	MOVF       FARG_move_rel_dy+1, 0
	BTFSS      STATUS+0, 0
	ADDLW      1
	CLRF       move_rel_ay_L0+1
	SUBWF      move_rel_ay_L0+1, 1
;MyProject-c-2.c,103 :: 		}
L_move_rel15:
;MyProject-c-2.c,105 :: 		Delay_us(10);
	MOVLW      9
	MOVWF      R13+0
L_move_rel16:
	DECFSZ     R13+0, 1
	GOTO       L_move_rel16
	NOP
	NOP
;MyProject-c-2.c,107 :: 		n = (ax > ay) ? ax : ay;
	MOVF       move_rel_ax_L0+1, 0
	SUBWF      move_rel_ay_L0+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__move_rel100
	MOVF       move_rel_ax_L0+0, 0
	SUBWF      move_rel_ay_L0+0, 0
L__move_rel100:
	BTFSC      STATUS+0, 0
	GOTO       L_move_rel17
	MOVF       move_rel_ax_L0+0, 0
	MOVWF      R0+0
	MOVF       move_rel_ax_L0+1, 0
	MOVWF      R0+1
	GOTO       L_move_rel18
L_move_rel17:
	MOVF       move_rel_ay_L0+0, 0
	MOVWF      R0+0
	MOVF       move_rel_ay_L0+1, 0
	MOVWF      R0+1
L_move_rel18:
	MOVF       R0+0, 0
	MOVWF      move_rel_n_L0+0
	MOVF       R0+1, 0
	MOVWF      move_rel_n_L0+1
;MyProject-c-2.c,109 :: 		ex = 0;
	CLRF       move_rel_ex_L0+0
	CLRF       move_rel_ex_L0+1
;MyProject-c-2.c,110 :: 		ey = 0;
	CLRF       move_rel_ey_L0+0
	CLRF       move_rel_ey_L0+1
;MyProject-c-2.c,112 :: 		for (i = 0; i < n; i++) {
	CLRF       move_rel_i_L0+0
	CLRF       move_rel_i_L0+1
L_move_rel19:
	MOVF       move_rel_n_L0+1, 0
	SUBWF      move_rel_i_L0+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__move_rel101
	MOVF       move_rel_n_L0+0, 0
	SUBWF      move_rel_i_L0+0, 0
L__move_rel101:
	BTFSC      STATUS+0, 0
	GOTO       L_move_rel20
;MyProject-c-2.c,113 :: 		sx = 0;
	CLRF       move_rel_sx_L0+0
;MyProject-c-2.c,114 :: 		sy = 0;
	CLRF       move_rel_sy_L0+0
;MyProject-c-2.c,116 :: 		ex += ax;
	MOVF       move_rel_ax_L0+0, 0
	ADDWF      move_rel_ex_L0+0, 0
	MOVWF      R1+0
	MOVF       move_rel_ex_L0+1, 0
	BTFSC      STATUS+0, 0
	ADDLW      1
	ADDWF      move_rel_ax_L0+1, 0
	MOVWF      R1+1
	MOVF       R1+0, 0
	MOVWF      move_rel_ex_L0+0
	MOVF       R1+1, 0
	MOVWF      move_rel_ex_L0+1
;MyProject-c-2.c,117 :: 		if (ex >= n) {
	MOVF       move_rel_n_L0+1, 0
	SUBWF      R1+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__move_rel102
	MOVF       move_rel_n_L0+0, 0
	SUBWF      R1+0, 0
L__move_rel102:
	BTFSS      STATUS+0, 0
	GOTO       L_move_rel22
;MyProject-c-2.c,118 :: 		ex -= n;
	MOVF       move_rel_n_L0+0, 0
	SUBWF      move_rel_ex_L0+0, 1
	BTFSS      STATUS+0, 0
	DECF       move_rel_ex_L0+1, 1
	MOVF       move_rel_n_L0+1, 0
	SUBWF      move_rel_ex_L0+1, 1
;MyProject-c-2.c,119 :: 		sx = 1;
	MOVLW      1
	MOVWF      move_rel_sx_L0+0
;MyProject-c-2.c,120 :: 		}
L_move_rel22:
;MyProject-c-2.c,122 :: 		ey += ay;
	MOVF       move_rel_ay_L0+0, 0
	ADDWF      move_rel_ey_L0+0, 0
	MOVWF      R1+0
	MOVF       move_rel_ey_L0+1, 0
	BTFSC      STATUS+0, 0
	ADDLW      1
	ADDWF      move_rel_ay_L0+1, 0
	MOVWF      R1+1
	MOVF       R1+0, 0
	MOVWF      move_rel_ey_L0+0
	MOVF       R1+1, 0
	MOVWF      move_rel_ey_L0+1
;MyProject-c-2.c,123 :: 		if (ey >= n) {
	MOVF       move_rel_n_L0+1, 0
	SUBWF      R1+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__move_rel103
	MOVF       move_rel_n_L0+0, 0
	SUBWF      R1+0, 0
L__move_rel103:
	BTFSS      STATUS+0, 0
	GOTO       L_move_rel23
;MyProject-c-2.c,124 :: 		ey -= n;
	MOVF       move_rel_n_L0+0, 0
	SUBWF      move_rel_ey_L0+0, 1
	BTFSS      STATUS+0, 0
	DECF       move_rel_ey_L0+1, 1
	MOVF       move_rel_n_L0+1, 0
	SUBWF      move_rel_ey_L0+1, 1
;MyProject-c-2.c,125 :: 		sy = 1;
	MOVLW      1
	MOVWF      move_rel_sy_L0+0
;MyProject-c-2.c,126 :: 		}
L_move_rel23:
;MyProject-c-2.c,128 :: 		pulse(sx, sy, STEP_DELAY_US);
	MOVF       move_rel_sx_L0+0, 0
	MOVWF      FARG_pulse_sx+0
	MOVF       move_rel_sy_L0+0, 0
	MOVWF      FARG_pulse_sy+0
	MOVLW      244
	MOVWF      FARG_pulse_d+0
	MOVLW      1
	MOVWF      FARG_pulse_d+1
	CALL       _pulse+0
;MyProject-c-2.c,112 :: 		for (i = 0; i < n; i++) {
	INCF       move_rel_i_L0+0, 1
	BTFSC      STATUS+0, 2
	INCF       move_rel_i_L0+1, 1
;MyProject-c-2.c,129 :: 		}
	GOTO       L_move_rel19
L_move_rel20:
;MyProject-c-2.c,130 :: 		}
L_end_move_rel:
	RETURN
; end of _move_rel

_do_home:

;MyProject-c-2.c,132 :: 		void do_home() {
;MyProject-c-2.c,135 :: 		set_pen(0);
	CLRF       FARG_set_pen_down+0
	CALL       _set_pen+0
;MyProject-c-2.c,137 :: 		X_DIR = X_DIR_INVERT;
	BCF        PORTD+0, 4
;MyProject-c-2.c,138 :: 		Delay_us(10);
	MOVLW      9
	MOVWF      R13+0
L_do_home24:
	DECFSZ     R13+0, 1
	GOTO       L_do_home24
	NOP
	NOP
;MyProject-c-2.c,140 :: 		while (LIM_X)
L_do_home25:
	BTFSS      PORTB+0, 0
	GOTO       L_do_home26
;MyProject-c-2.c,141 :: 		pulse(1, 0, HOME_DELAY_US);
	MOVLW      1
	MOVWF      FARG_pulse_sx+0
	CLRF       FARG_pulse_sy+0
	MOVLW      32
	MOVWF      FARG_pulse_d+0
	MOVLW      3
	MOVWF      FARG_pulse_d+1
	CALL       _pulse+0
	GOTO       L_do_home25
L_do_home26:
;MyProject-c-2.c,143 :: 		X_DIR = !X_DIR_INVERT;
	BSF        PORTD+0, 4
;MyProject-c-2.c,144 :: 		Delay_us(10);
	MOVLW      9
	MOVWF      R13+0
L_do_home27:
	DECFSZ     R13+0, 1
	GOTO       L_do_home27
	NOP
	NOP
;MyProject-c-2.c,146 :: 		for (i = 0; i < HOME_BACKOFF; i++)
	CLRF       do_home_i_L0+0
	CLRF       do_home_i_L0+1
L_do_home28:
	MOVLW      1
	SUBWF      do_home_i_L0+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__do_home105
	MOVLW      144
	SUBWF      do_home_i_L0+0, 0
L__do_home105:
	BTFSC      STATUS+0, 0
	GOTO       L_do_home29
;MyProject-c-2.c,147 :: 		pulse(1, 0, HOME_DELAY_US);
	MOVLW      1
	MOVWF      FARG_pulse_sx+0
	CLRF       FARG_pulse_sy+0
	MOVLW      32
	MOVWF      FARG_pulse_d+0
	MOVLW      3
	MOVWF      FARG_pulse_d+1
	CALL       _pulse+0
;MyProject-c-2.c,146 :: 		for (i = 0; i < HOME_BACKOFF; i++)
	INCF       do_home_i_L0+0, 1
	BTFSC      STATUS+0, 2
	INCF       do_home_i_L0+1, 1
;MyProject-c-2.c,147 :: 		pulse(1, 0, HOME_DELAY_US);
	GOTO       L_do_home28
L_do_home29:
;MyProject-c-2.c,149 :: 		Y_DIR = Y_DIR_INVERT;
	BCF        PORTD+0, 6
;MyProject-c-2.c,150 :: 		Delay_us(10);
	MOVLW      9
	MOVWF      R13+0
L_do_home31:
	DECFSZ     R13+0, 1
	GOTO       L_do_home31
	NOP
	NOP
;MyProject-c-2.c,152 :: 		while (LIM_Y)
L_do_home32:
	BTFSS      PORTB+0, 1
	GOTO       L_do_home33
;MyProject-c-2.c,153 :: 		pulse(0, 1, HOME_DELAY_US);
	CLRF       FARG_pulse_sx+0
	MOVLW      1
	MOVWF      FARG_pulse_sy+0
	MOVLW      32
	MOVWF      FARG_pulse_d+0
	MOVLW      3
	MOVWF      FARG_pulse_d+1
	CALL       _pulse+0
	GOTO       L_do_home32
L_do_home33:
;MyProject-c-2.c,155 :: 		Y_DIR = !Y_DIR_INVERT;
	BSF        PORTD+0, 6
;MyProject-c-2.c,156 :: 		Delay_us(10);
	MOVLW      9
	MOVWF      R13+0
L_do_home34:
	DECFSZ     R13+0, 1
	GOTO       L_do_home34
	NOP
	NOP
;MyProject-c-2.c,158 :: 		for (i = 0; i < HOME_BACKOFF; i++)
	CLRF       do_home_i_L0+0
	CLRF       do_home_i_L0+1
L_do_home35:
	MOVLW      1
	SUBWF      do_home_i_L0+1, 0
	BTFSS      STATUS+0, 2
	GOTO       L__do_home106
	MOVLW      144
	SUBWF      do_home_i_L0+0, 0
L__do_home106:
	BTFSC      STATUS+0, 0
	GOTO       L_do_home36
;MyProject-c-2.c,159 :: 		pulse(0, 1, HOME_DELAY_US);
	CLRF       FARG_pulse_sx+0
	MOVLW      1
	MOVWF      FARG_pulse_sy+0
	MOVLW      32
	MOVWF      FARG_pulse_d+0
	MOVLW      3
	MOVWF      FARG_pulse_d+1
	CALL       _pulse+0
;MyProject-c-2.c,158 :: 		for (i = 0; i < HOME_BACKOFF; i++)
	INCF       do_home_i_L0+0, 1
	BTFSC      STATUS+0, 2
	INCF       do_home_i_L0+1, 1
;MyProject-c-2.c,159 :: 		pulse(0, 1, HOME_DELAY_US);
	GOTO       L_do_home35
L_do_home36:
;MyProject-c-2.c,160 :: 		}
L_end_do_home:
	RETURN
; end of _do_home

_read_line:

;MyProject-c-2.c,162 :: 		void read_line() {
;MyProject-c-2.c,166 :: 		i = 0;
	CLRF       read_line_i_L0+0
;MyProject-c-2.c,168 :: 		while (1) {
L_read_line38:
;MyProject-c-2.c,169 :: 		if (RCSTA.OERR) {
	BTFSS      RCSTA+0, 1
	GOTO       L_read_line40
;MyProject-c-2.c,170 :: 		RCSTA.CREN = 0;
	BCF        RCSTA+0, 4
;MyProject-c-2.c,171 :: 		RCSTA.CREN = 1;
	BSF        RCSTA+0, 4
;MyProject-c-2.c,172 :: 		}
L_read_line40:
;MyProject-c-2.c,174 :: 		if (UART1_Data_Ready()) {
	CALL       _UART1_Data_Ready+0
	MOVF       R0+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_read_line41
;MyProject-c-2.c,175 :: 		c = UART1_Read();
	CALL       _UART1_Read+0
	MOVF       R0+0, 0
	MOVWF      read_line_c_L0+0
;MyProject-c-2.c,177 :: 		if (c == '\n' || c == '\r') {
	MOVF       R0+0, 0
	XORLW      10
	BTFSC      STATUS+0, 2
	GOTO       L__read_line86
	MOVF       read_line_c_L0+0, 0
	XORLW      13
	BTFSC      STATUS+0, 2
	GOTO       L__read_line86
	GOTO       L_read_line44
L__read_line86:
;MyProject-c-2.c,178 :: 		if (i > 0) {
	MOVF       read_line_i_L0+0, 0
	SUBLW      0
	BTFSC      STATUS+0, 0
	GOTO       L_read_line45
;MyProject-c-2.c,179 :: 		line[i] = 0;
	MOVF       read_line_i_L0+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	CLRF       INDF+0
;MyProject-c-2.c,180 :: 		return;
	GOTO       L_end_read_line
;MyProject-c-2.c,181 :: 		}
L_read_line45:
;MyProject-c-2.c,182 :: 		}
	GOTO       L_read_line46
L_read_line44:
;MyProject-c-2.c,183 :: 		else if (i < 23) {
	MOVLW      23
	SUBWF      read_line_i_L0+0, 0
	BTFSC      STATUS+0, 0
	GOTO       L_read_line47
;MyProject-c-2.c,184 :: 		if (c >= 'a' && c <= 'z')
	MOVLW      97
	SUBWF      read_line_c_L0+0, 0
	BTFSS      STATUS+0, 0
	GOTO       L_read_line50
	MOVF       read_line_c_L0+0, 0
	SUBLW      122
	BTFSS      STATUS+0, 0
	GOTO       L_read_line50
L__read_line85:
;MyProject-c-2.c,185 :: 		c -= 32;
	MOVLW      32
	SUBWF      read_line_c_L0+0, 1
L_read_line50:
;MyProject-c-2.c,187 :: 		line[i] = c;
	MOVF       read_line_i_L0+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVF       read_line_c_L0+0, 0
	MOVWF      INDF+0
;MyProject-c-2.c,188 :: 		i++;
	INCF       read_line_i_L0+0, 1
;MyProject-c-2.c,189 :: 		}
L_read_line47:
L_read_line46:
;MyProject-c-2.c,190 :: 		}
L_read_line41:
;MyProject-c-2.c,191 :: 		}
	GOTO       L_read_line38
;MyProject-c-2.c,192 :: 		}
L_end_read_line:
	RETURN
; end of _read_line

_parse_int:

;MyProject-c-2.c,194 :: 		char parse_int() {
;MyProject-c-2.c,198 :: 		neg = 0;
	CLRF       parse_int_neg_L0+0
;MyProject-c-2.c,199 :: 		got = 0;
	CLRF       parse_int_got_L0+0
;MyProject-c-2.c,200 :: 		v = 0;
	CLRF       parse_int_v_L0+0
	CLRF       parse_int_v_L0+1
;MyProject-c-2.c,202 :: 		while (line[pidx] == ' ')
L_parse_int51:
	MOVF       _pidx+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVF       INDF+0, 0
	XORLW      32
	BTFSS      STATUS+0, 2
	GOTO       L_parse_int52
;MyProject-c-2.c,203 :: 		pidx++;
	INCF       _pidx+0, 1
	GOTO       L_parse_int51
L_parse_int52:
;MyProject-c-2.c,205 :: 		if (line[pidx] == '-') {
	MOVF       _pidx+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVF       INDF+0, 0
	XORLW      45
	BTFSS      STATUS+0, 2
	GOTO       L_parse_int53
;MyProject-c-2.c,206 :: 		neg = 1;
	MOVLW      1
	MOVWF      parse_int_neg_L0+0
;MyProject-c-2.c,207 :: 		pidx++;
	INCF       _pidx+0, 1
;MyProject-c-2.c,208 :: 		}
	GOTO       L_parse_int54
L_parse_int53:
;MyProject-c-2.c,209 :: 		else if (line[pidx] == '+') {
	MOVF       _pidx+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVF       INDF+0, 0
	XORLW      43
	BTFSS      STATUS+0, 2
	GOTO       L_parse_int55
;MyProject-c-2.c,210 :: 		pidx++;
	INCF       _pidx+0, 1
;MyProject-c-2.c,211 :: 		}
L_parse_int55:
L_parse_int54:
;MyProject-c-2.c,213 :: 		while (line[pidx] >= '0' && line[pidx] <= '9') {
L_parse_int56:
	MOVF       _pidx+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVLW      48
	SUBWF      INDF+0, 0
	BTFSS      STATUS+0, 0
	GOTO       L_parse_int57
	MOVF       _pidx+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVF       INDF+0, 0
	SUBLW      57
	BTFSS      STATUS+0, 0
	GOTO       L_parse_int57
L__parse_int88:
;MyProject-c-2.c,214 :: 		if (v > 3000)
	MOVF       parse_int_v_L0+1, 0
	SUBLW      11
	BTFSS      STATUS+0, 2
	GOTO       L__parse_int109
	MOVF       parse_int_v_L0+0, 0
	SUBLW      184
L__parse_int109:
	BTFSC      STATUS+0, 0
	GOTO       L_parse_int60
;MyProject-c-2.c,215 :: 		return 0;
	CLRF       R0+0
	GOTO       L_end_parse_int
L_parse_int60:
;MyProject-c-2.c,217 :: 		v = v * 10 + (line[pidx] - '0');
	MOVF       parse_int_v_L0+0, 0
	MOVWF      R0+0
	MOVF       parse_int_v_L0+1, 0
	MOVWF      R0+1
	MOVLW      10
	MOVWF      R4+0
	MOVLW      0
	MOVWF      R4+1
	CALL       _Mul_16x16_U+0
	MOVF       _pidx+0, 0
	ADDLW      _line+0
	MOVWF      FSR
	MOVLW      48
	SUBWF      INDF+0, 0
	MOVWF      R2+0
	CLRF       R2+1
	BTFSS      STATUS+0, 0
	DECF       R2+1, 1
	MOVF       R2+0, 0
	ADDWF      R0+0, 0
	MOVWF      parse_int_v_L0+0
	MOVF       R0+1, 0
	BTFSC      STATUS+0, 0
	ADDLW      1
	ADDWF      R2+1, 0
	MOVWF      parse_int_v_L0+1
;MyProject-c-2.c,218 :: 		pidx++;
	INCF       _pidx+0, 1
;MyProject-c-2.c,219 :: 		got = 1;
	MOVLW      1
	MOVWF      parse_int_got_L0+0
;MyProject-c-2.c,220 :: 		}
	GOTO       L_parse_int56
L_parse_int57:
;MyProject-c-2.c,222 :: 		if (!got || v > MAX_STEPS)
	MOVF       parse_int_got_L0+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L__parse_int87
	MOVF       parse_int_v_L0+1, 0
	SUBLW      117
	BTFSS      STATUS+0, 2
	GOTO       L__parse_int110
	MOVF       parse_int_v_L0+0, 0
	SUBLW      48
L__parse_int110:
	BTFSS      STATUS+0, 0
	GOTO       L__parse_int87
	GOTO       L_parse_int63
L__parse_int87:
;MyProject-c-2.c,223 :: 		return 0;
	CLRF       R0+0
	GOTO       L_end_parse_int
L_parse_int63:
;MyProject-c-2.c,225 :: 		if (neg)
	MOVF       parse_int_neg_L0+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_parse_int64
;MyProject-c-2.c,226 :: 		pval = -(int)v;
	MOVF       parse_int_v_L0+0, 0
	SUBLW      0
	MOVWF      _pval+0
	MOVF       parse_int_v_L0+1, 0
	BTFSS      STATUS+0, 0
	ADDLW      1
	CLRF       _pval+1
	SUBWF      _pval+1, 1
	GOTO       L_parse_int65
L_parse_int64:
;MyProject-c-2.c,228 :: 		pval = (int)v;
	MOVF       parse_int_v_L0+0, 0
	MOVWF      _pval+0
	MOVF       parse_int_v_L0+1, 0
	MOVWF      _pval+1
L_parse_int65:
;MyProject-c-2.c,230 :: 		return 1;
	MOVLW      1
	MOVWF      R0+0
;MyProject-c-2.c,231 :: 		}
L_end_parse_int:
	RETURN
; end of _parse_int

_process:

;MyProject-c-2.c,233 :: 		void process() {
;MyProject-c-2.c,237 :: 		cmd = line[0];
	MOVF       _line+0, 0
	MOVWF      process_cmd_L0+0
;MyProject-c-2.c,239 :: 		if (cmd == 'U' && line[1] == 0) {
	MOVF       _line+0, 0
	XORLW      85
	BTFSS      STATUS+0, 2
	GOTO       L_process68
	MOVF       _line+1, 0
	XORLW      0
	BTFSS      STATUS+0, 2
	GOTO       L_process68
L__process91:
;MyProject-c-2.c,240 :: 		set_pen(0);
	CLRF       FARG_set_pen_down+0
	CALL       _set_pen+0
;MyProject-c-2.c,241 :: 		UART1_Write_Text("OK\r\n");
	MOVLW      ?lstr1_MyProject_45c_452+0
	MOVWF      FARG_UART1_Write_Text_uart_text+0
	CALL       _UART1_Write_Text+0
;MyProject-c-2.c,242 :: 		}
	GOTO       L_process69
L_process68:
;MyProject-c-2.c,243 :: 		else if (cmd == 'D' && line[1] == 0) {
	MOVF       process_cmd_L0+0, 0
	XORLW      68
	BTFSS      STATUS+0, 2
	GOTO       L_process72
	MOVF       _line+1, 0
	XORLW      0
	BTFSS      STATUS+0, 2
	GOTO       L_process72
L__process90:
;MyProject-c-2.c,244 :: 		set_pen(1);
	MOVLW      1
	MOVWF      FARG_set_pen_down+0
	CALL       _set_pen+0
;MyProject-c-2.c,245 :: 		UART1_Write_Text("OK\r\n");
	MOVLW      ?lstr2_MyProject_45c_452+0
	MOVWF      FARG_UART1_Write_Text_uart_text+0
	CALL       _UART1_Write_Text+0
;MyProject-c-2.c,246 :: 		}
	GOTO       L_process73
L_process72:
;MyProject-c-2.c,247 :: 		else if (cmd == 'H' && line[1] == 0) {
	MOVF       process_cmd_L0+0, 0
	XORLW      72
	BTFSS      STATUS+0, 2
	GOTO       L_process76
	MOVF       _line+1, 0
	XORLW      0
	BTFSS      STATUS+0, 2
	GOTO       L_process76
L__process89:
;MyProject-c-2.c,248 :: 		do_home();
	CALL       _do_home+0
;MyProject-c-2.c,249 :: 		UART1_Write_Text("OK\r\n");
	MOVLW      ?lstr3_MyProject_45c_452+0
	MOVWF      FARG_UART1_Write_Text_uart_text+0
	CALL       _UART1_Write_Text+0
;MyProject-c-2.c,250 :: 		}
	GOTO       L_process77
L_process76:
;MyProject-c-2.c,251 :: 		else if (cmd == 'M') {
	MOVF       process_cmd_L0+0, 0
	XORLW      77
	BTFSS      STATUS+0, 2
	GOTO       L_process78
;MyProject-c-2.c,252 :: 		pidx = 1;
	MOVLW      1
	MOVWF      _pidx+0
;MyProject-c-2.c,254 :: 		if (parse_int()) {
	CALL       _parse_int+0
	MOVF       R0+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_process79
;MyProject-c-2.c,255 :: 		dx = pval;
	MOVF       _pval+0, 0
	MOVWF      process_dx_L0+0
	MOVF       _pval+1, 0
	MOVWF      process_dx_L0+1
;MyProject-c-2.c,257 :: 		if (parse_int()) {
	CALL       _parse_int+0
	MOVF       R0+0, 0
	BTFSC      STATUS+0, 2
	GOTO       L_process80
;MyProject-c-2.c,260 :: 		move_rel(dx, dy);
	MOVF       process_dx_L0+0, 0
	MOVWF      FARG_move_rel_dx+0
	MOVF       process_dx_L0+1, 0
	MOVWF      FARG_move_rel_dx+1
	MOVF       _pval+0, 0
	MOVWF      FARG_move_rel_dy+0
	MOVF       _pval+1, 0
	MOVWF      FARG_move_rel_dy+1
	CALL       _move_rel+0
;MyProject-c-2.c,262 :: 		UART1_Write_Text("OK\r\n");
	MOVLW      ?lstr4_MyProject_45c_452+0
	MOVWF      FARG_UART1_Write_Text_uart_text+0
	CALL       _UART1_Write_Text+0
;MyProject-c-2.c,263 :: 		return;
	GOTO       L_end_process
;MyProject-c-2.c,264 :: 		}
L_process80:
;MyProject-c-2.c,265 :: 		}
L_process79:
;MyProject-c-2.c,267 :: 		UART1_Write_Text("ERR\r\n");
	MOVLW      ?lstr5_MyProject_45c_452+0
	MOVWF      FARG_UART1_Write_Text_uart_text+0
	CALL       _UART1_Write_Text+0
;MyProject-c-2.c,268 :: 		}
	GOTO       L_process81
L_process78:
;MyProject-c-2.c,270 :: 		UART1_Write_Text("ERR\r\n");
	MOVLW      ?lstr6_MyProject_45c_452+0
	MOVWF      FARG_UART1_Write_Text_uart_text+0
	CALL       _UART1_Write_Text+0
;MyProject-c-2.c,271 :: 		}
L_process81:
L_process77:
L_process73:
L_process69:
;MyProject-c-2.c,272 :: 		}
L_end_process:
	RETURN
; end of _process

_main:

;MyProject-c-2.c,274 :: 		void main() {
;MyProject-c-2.c,275 :: 		ADCON1 = 0x07;
	MOVLW      7
	MOVWF      ADCON1+0
;MyProject-c-2.c,277 :: 		TRISA = 0x00;
	CLRF       TRISA+0
;MyProject-c-2.c,278 :: 		TRISB = 0xFF;
	MOVLW      255
	MOVWF      TRISB+0
;MyProject-c-2.c,279 :: 		TRISC = 0b10000000;
	MOVLW      128
	MOVWF      TRISC+0
;MyProject-c-2.c,280 :: 		TRISD = 0x00;
	CLRF       TRISD+0
;MyProject-c-2.c,282 :: 		PORTC = 0;
	CLRF       PORTC+0
;MyProject-c-2.c,283 :: 		PORTD = 0;
	CLRF       PORTD+0
;MyProject-c-2.c,285 :: 		UART1_Init(9600);
	MOVLW      77
	MOVWF      SPBRG+0
	BSF        TXSTA+0, 2
	CALL       _UART1_Init+0
;MyProject-c-2.c,286 :: 		Delay_ms(100);
	MOVLW      2
	MOVWF      R11+0
	MOVLW      134
	MOVWF      R12+0
	MOVLW      153
	MOVWF      R13+0
L_main82:
	DECFSZ     R13+0, 1
	GOTO       L_main82
	DECFSZ     R12+0, 1
	GOTO       L_main82
	DECFSZ     R11+0, 1
	GOTO       L_main82
;MyProject-c-2.c,288 :: 		pen_ticks = PEN_UP_US * TICKS_PER_US;
	MOVLW      236
	MOVWF      _pen_ticks+0
	MOVLW      19
	MOVWF      _pen_ticks+1
;MyProject-c-2.c,289 :: 		servo_high = 0;
	CLRF       _servo_high+0
;MyProject-c-2.c,291 :: 		T1CON = 0x01;
	MOVLW      1
	MOVWF      T1CON+0
;MyProject-c-2.c,293 :: 		TMR1H = 0xFF;
	MOVLW      255
	MOVWF      TMR1H+0
;MyProject-c-2.c,294 :: 		TMR1L = 0x00;
	CLRF       TMR1L+0
;MyProject-c-2.c,296 :: 		PIR1.TMR1IF = 0;
	BCF        PIR1+0, 0
;MyProject-c-2.c,297 :: 		PIE1.TMR1IE = 1;
	BSF        PIE1+0, 0
;MyProject-c-2.c,299 :: 		INTCON.PEIE = 1;
	BSF        INTCON+0, 6
;MyProject-c-2.c,300 :: 		INTCON.GIE = 1;
	BSF        INTCON+0, 7
;MyProject-c-2.c,302 :: 		while (1) {
L_main83:
;MyProject-c-2.c,303 :: 		read_line();
	CALL       _read_line+0
;MyProject-c-2.c,304 :: 		process();
	CALL       _process+0
;MyProject-c-2.c,305 :: 		}
	GOTO       L_main83
;MyProject-c-2.c,306 :: 		}
L_end_main:
	GOTO       $+0
; end of _main
