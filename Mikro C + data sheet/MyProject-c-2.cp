#line 1 "D:/third year 1st/embeded/PROJECT/c/MyProject-c-2.c"
#line 30 "D:/third year 1st/embeded/PROJECT/c/MyProject-c-2.c"
unsigned int pen_ticks;
char servo_high;
char line[24];
char pidx;
int pval;

void interrupt() {
 unsigned int t;

 if (PIR1.TMR1IF) {
 PIR1.TMR1IF = 0;

 if (servo_high) {
  PORTC.F2  = 0;
 servo_high = 0;
 t = 65535U - ( 60000U  - pen_ticks);
 }
 else {
  PORTC.F2  = 1;
 servo_high = 1;
 t = 65535U - pen_ticks;
 }

 TMR1H = t >> 8;
 TMR1L = t;
 }
}

void set_pen(char down) {
 if (down)
 pen_ticks =  1300  *  3 ;
 else
 pen_ticks =  1700  *  3 ;

 Delay_ms( 250 );
}

void pulse(char sx, char sy, unsigned int d) {
 unsigned int i;

 if (sx)  PORTD.F5  = 1;
 if (sy)  PORTD.F7  = 1;

 Delay_us(5);

  PORTD.F5  = 0;
  PORTD.F7  = 0;

 for (i = 0; i < d; i++) {
 Delay_us(1);
 }
}

void move_rel(int dx, int dy) {
 unsigned int ax, ay, n, ex, ey, i;
 char sx, sy;

 if (dx >= 0) {
  PORTD.F4  = ! 0 ;
 ax = dx;
 }
 else {
  PORTD.F4  =  0 ;
 ax = -dx;
 }

 if (dy >= 0) {
  PORTD.F6  = ! 0 ;
 ay = dy;
 }
 else {
  PORTD.F6  =  0 ;
 ay = -dy;
 }

 Delay_us(10);

 n = (ax > ay) ? ax : ay;

 ex = 0;
 ey = 0;

 for (i = 0; i < n; i++) {
 sx = 0;
 sy = 0;

 ex += ax;
 if (ex >= n) {
 ex -= n;
 sx = 1;
 }

 ey += ay;
 if (ey >= n) {
 ey -= n;
 sy = 1;
 }

 pulse(sx, sy,  500 );
 }
}

void do_home() {
 unsigned int i;

 set_pen(0);

  PORTD.F4  =  0 ;
 Delay_us(10);

 while ( PORTB.F0 )
 pulse(1, 0,  800 );

  PORTD.F4  = ! 0 ;
 Delay_us(10);

 for (i = 0; i <  400 ; i++)
 pulse(1, 0,  800 );

  PORTD.F6  =  0 ;
 Delay_us(10);

 while ( PORTB.F1 )
 pulse(0, 1,  800 );

  PORTD.F6  = ! 0 ;
 Delay_us(10);

 for (i = 0; i <  400 ; i++)
 pulse(0, 1,  800 );
}

void read_line() {
 char c;
 char i;

 i = 0;

 while (1) {
 if (RCSTA.OERR) {
 RCSTA.CREN = 0;
 RCSTA.CREN = 1;
 }

 if (UART1_Data_Ready()) {
 c = UART1_Read();

 if (c == '\n' || c == '\r') {
 if (i > 0) {
 line[i] = 0;
 return;
 }
 }
 else if (i < 23) {
 if (c >= 'a' && c <= 'z')
 c -= 32;

 line[i] = c;
 i++;
 }
 }
 }
}

char parse_int() {
 char neg, got;
 unsigned int v;

 neg = 0;
 got = 0;
 v = 0;

 while (line[pidx] == ' ')
 pidx++;

 if (line[pidx] == '-') {
 neg = 1;
 pidx++;
 }
 else if (line[pidx] == '+') {
 pidx++;
 }

 while (line[pidx] >= '0' && line[pidx] <= '9') {
 if (v > 3000)
 return 0;

 v = v * 10 + (line[pidx] - '0');
 pidx++;
 got = 1;
 }

 if (!got || v >  30000 )
 return 0;

 if (neg)
 pval = -(int)v;
 else
 pval = (int)v;

 return 1;
}

void process() {
 char cmd;
 int dx, dy;

 cmd = line[0];

 if (cmd == 'U' && line[1] == 0) {
 set_pen(0);
 UART1_Write_Text("OK\r\n");
 }
 else if (cmd == 'D' && line[1] == 0) {
 set_pen(1);
 UART1_Write_Text("OK\r\n");
 }
 else if (cmd == 'H' && line[1] == 0) {
 do_home();
 UART1_Write_Text("OK\r\n");
 }
 else if (cmd == 'M') {
 pidx = 1;

 if (parse_int()) {
 dx = pval;

 if (parse_int()) {
 dy = pval;

 move_rel(dx, dy);

 UART1_Write_Text("OK\r\n");
 return;
 }
 }

 UART1_Write_Text("ERR\r\n");
 }
 else {
 UART1_Write_Text("ERR\r\n");
 }
}

void main() {
 ADCON1 = 0x07;

 TRISA = 0x00;
 TRISB = 0xFF;
 TRISC = 0b10000000;
 TRISD = 0x00;

 PORTC = 0;
 PORTD = 0;

 UART1_Init(9600);
 Delay_ms(100);

 pen_ticks =  1700  *  3 ;
 servo_high = 0;

 T1CON = 0x01;

 TMR1H = 0xFF;
 TMR1L = 0x00;

 PIR1.TMR1IF = 0;
 PIE1.TMR1IE = 1;

 INTCON.PEIE = 1;
 INTCON.GIE = 1;

 while (1) {
 read_line();
 process();
 }
}
