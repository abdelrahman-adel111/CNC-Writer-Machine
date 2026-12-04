
/*
 * CNC Writer firmware
 * PIC16F877A - mikroC PRO for PIC v6.0.0
 */

#define STEP_DELAY_US   500
#define HOME_DELAY_US   800
#define HOME_BACKOFF    400
#define MAX_STEPS       30000

#define PEN_UP_US       1700
#define PEN_DOWN_US     1300
#define PEN_SETTLE_MS   250

#define X_DIR_INVERT    0
#define Y_DIR_INVERT    0

#define X_STEP  PORTD.F5
#define X_DIR   PORTD.F4
#define Y_STEP  PORTD.F7
#define Y_DIR   PORTD.F6
#define SERVO   PORTC.F2
#define LIM_X   PORTB.F0
#define LIM_Y   PORTB.F1

#define TICKS_PER_US  3
#define SERVO_PERIOD  60000U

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
            SERVO = 0;
            servo_high = 0;
            t = 65535U - (SERVO_PERIOD - pen_ticks);
        }
        else {
            SERVO = 1;
            servo_high = 1;
            t = 65535U - pen_ticks;
        }

        TMR1H = t >> 8;
        TMR1L = t;
    }
}

void set_pen(char down) {
    if (down)
        pen_ticks = PEN_DOWN_US * TICKS_PER_US;
    else
        pen_ticks = PEN_UP_US * TICKS_PER_US;

    Delay_ms(PEN_SETTLE_MS);
}

void pulse(char sx, char sy, unsigned int d) {
    unsigned int i;

    if (sx) X_STEP = 1;
    if (sy) Y_STEP = 1;

    Delay_us(5);

    X_STEP = 0;
    Y_STEP = 0;

    for (i = 0; i < d; i++) {
        Delay_us(1);
    }
}

void move_rel(int dx, int dy) {
    unsigned int ax, ay, n, ex, ey, i;
    char sx, sy;

    if (dx >= 0) {
        X_DIR = !X_DIR_INVERT;
        ax = dx;
    }
    else {
        X_DIR = X_DIR_INVERT;
        ax = -dx;
    }

    if (dy >= 0) {
        Y_DIR = !Y_DIR_INVERT;
        ay = dy;
    }
    else {
        Y_DIR = Y_DIR_INVERT;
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

        pulse(sx, sy, STEP_DELAY_US);
    }
}

void do_home() {
    unsigned int i;

    set_pen(0);

    X_DIR = X_DIR_INVERT;
    Delay_us(10);

    while (LIM_X)
        pulse(1, 0, HOME_DELAY_US);

    X_DIR = !X_DIR_INVERT;
    Delay_us(10);

    for (i = 0; i < HOME_BACKOFF; i++)
        pulse(1, 0, HOME_DELAY_US);

    Y_DIR = Y_DIR_INVERT;
    Delay_us(10);

    while (LIM_Y)
        pulse(0, 1, HOME_DELAY_US);

    Y_DIR = !Y_DIR_INVERT;
    Delay_us(10);

    for (i = 0; i < HOME_BACKOFF; i++)
        pulse(0, 1, HOME_DELAY_US);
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

    if (!got || v > MAX_STEPS)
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

    pen_ticks = PEN_UP_US * TICKS_PER_US;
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
