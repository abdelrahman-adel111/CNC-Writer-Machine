/*
 * CNC Writer Firmware - Final Production Release (Under 2K Demo Limit)
 * MCU: PIC16F877A @ 12 MHz | Compiler: mikroC PRO for PIC v6.0.0
 * Config: FOSC=HS, LVP=OFF, DEBUG=OFF, WDT=OFF (0x3F4A)
 */

#define STEP_DELAY_US       500
#define HOME_DELAY_US       800
#define HOME_BACKOFF        400
#define HOME_MAX_STEPS      60000UL
#define MAX_STEPS           100000L
#define HOME_DEBOUNCE_MS    5

#define PEN_UP_US           1700
#define PEN_DOWN_US         1300
#define PEN_SETTLE_MS       250

// Limit Switches: Active-High (0 = Normal, 1 = Pressed)
#define LIMITS_INSTALLED    1
#define LIM_ACTIVE          1
#define LIMIT_GUARD         1

#define X_DIR_INVERT        0
#define Y_DIR_INVERT        0

#define TICKS_PER_US        3U
#define SERVO_PERIOD        60000U

#define SERVO       PORTB.F0
#define X_STEP      PORTB.F1
#define X_DIR       PORTB.F2
#define Y_STEP      PORTB.F3
#define Y_DIR       PORTB.F4
#define MOTOR_EN    PORTB.F5
#define LIM_X       PORTB.F6
#define LIM_Y       PORTB.F7

volatile unsigned int pen_ticks;
volatile char servo_high;

char line[32];
char pidx;
long pval;
char line_invalid;

void interrupt() {
    unsigned int t;
    if (PIR1.TMR1IF) {
        PIR1.TMR1IF = 0;
        if (servo_high) {
            SERVO = 0;
            servo_high = 0;
            t = (unsigned int)(65536UL - (SERVO_PERIOD - pen_ticks));
        } else {
            SERVO = 1;
            servo_high = 1;
            t = (unsigned int)(65536UL - pen_ticks);
        }
        TMR1H = t >> 8;
        TMR1L = t & 0xFF;
    }
}

void variable_delay_us(unsigned int us) {
    while (us >= 10) { Delay_us(10); us -= 10; }
    while (us > 0) { Delay_us(1); us--; }
}

void set_pen(char pen_down) {
    unsigned int new_ticks;
    char gie_state;
    new_ticks = pen_down ? (PEN_DOWN_US * TICKS_PER_US) : (PEN_UP_US * TICKS_PER_US);
    gie_state = INTCON.GIE;
    INTCON.GIE = 0;
    pen_ticks = new_ticks;
    INTCON.GIE = gie_state;
    Delay_ms(PEN_SETTLE_MS);
}

void pulse(char sx, char sy, unsigned int d) {
    char gie_state;
    gie_state = INTCON.GIE;
    INTCON.GIE = 0;
    if (sx) { X_STEP = 1; asm nop; }
    if (sy) { Y_STEP = 1; asm nop; }
    INTCON.GIE = gie_state;

    Delay_us(5);

    gie_state = INTCON.GIE;
    INTCON.GIE = 0;
    X_STEP = 0; asm nop; Y_STEP = 0;
    INTCON.GIE = gie_state;

    variable_delay_us(d);
}

void set_dir(char is_y, char forward) {
    char gie_state;
    gie_state = INTCON.GIE;
    INTCON.GIE = 0;
    if (is_y) Y_DIR = forward ? !Y_DIR_INVERT : Y_DIR_INVERT;
    else      X_DIR = forward ? !X_DIR_INVERT : X_DIR_INVERT;
    INTCON.GIE = gie_state;
    Delay_us(10);
}

char lim_hit(char is_y, char slow) {
    char state;
    if (!LIMITS_INSTALLED) return 0;
    state = is_y ? LIM_Y : LIM_X;
    if (state != LIM_ACTIVE) return 0;
    if (slow) Delay_ms(HOME_DEBOUNCE_MS);
    else      Delay_us(100);
    state = is_y ? LIM_Y : LIM_X;
    return (state == LIM_ACTIVE);
}

char move_rel(long dx, long dy) {
    unsigned long ax, ay, n, ex, ey, i;
    char sx, sy, xneg, yneg;

    xneg = (dx < 0);
    yneg = (dy < 0);

    set_dir(0, !xneg);
    ax = xneg ? (unsigned long)(-dx) : (unsigned long)dx;

    set_dir(1, !yneg);
    ay = yneg ? (unsigned long)(-dy) : (unsigned long)dy;

    n = (ax > ay) ? ax : ay;
    if (n == 0) return 1;

    ex = 0;
    ey = 0;

    for (i = 0; i < n; i++) {
        if (LIMIT_GUARD && LIMITS_INSTALLED) {
            if (xneg && lim_hit(0, 0)) return 0;
            if (yneg && lim_hit(1, 0)) return 0;
        }

        sx = 0; sy = 0;
        ex += ax;
        if (ex >= n) { ex -= n; sx = 1; }
        ey += ay;
        if (ey >= n) { ey -= n; sy = 1; }

        pulse(sx, sy, STEP_DELAY_US);
    }
    return 1;
}

char home_axis(char is_y) {
    unsigned long i;
    char sx, sy;

    sx = is_y ? 0 : 1;
    sy = is_y ? 1 : 0;

    // If switch is already triggered, back off first to release it
    if (lim_hit(is_y, 1)) {
        set_dir(is_y, 1);
        i = 0;
        while (lim_hit(is_y, 1)) {
            if (i++ >= HOME_BACKOFF) return 0;
            pulse(sx, sy, HOME_DELAY_US);
        }
        if (lim_hit(is_y, 1)) return 0;
    }

    // Approach switch until triggered
    set_dir(is_y, 0);
    i = 0;
    while (!lim_hit(is_y, 1)) {
        if (i++ >= HOME_MAX_STEPS) return 0;
        pulse(sx, sy, HOME_DELAY_US);
    }

    // Final backoff and verify switch released
    set_dir(is_y, 1);
    for (i = 0; i < HOME_BACKOFF; i++) pulse(sx, sy, HOME_DELAY_US);
    if (lim_hit(is_y, 1)) return 0;

    return 1;
}

char do_home() {
    set_pen(0);
    if (!LIMITS_INSTALLED) return 1;
    if (!home_axis(0)) return 0;
    if (!home_axis(1)) return 0;
    return 1;
}

void read_line() {
    char c, i, overflow;
    i = 0; overflow = 0; line_invalid = 0;

    while (1) {
        if (RCSTA.OERR) {
            RCSTA.CREN = 0;
            RCSTA.CREN = 1;
        }
        if (UART1_Data_Ready()) {
            c = UART1_Read();
            if (c == '\n' || c == '\r') {
                if (i > 0 || overflow) {
                    line[i] = 0;
                    line_invalid = overflow;
                    return;
                }
            } else if (i < 31) {
                if (c >= 'a' && c <= 'z') c -= 32;
                line[i++] = c;
            } else {
                overflow = 1;
            }
        }
    }
}

char parse_long() {
    char neg, got, digits;
    unsigned long v;
    neg = 0; got = 0; digits = 0; v = 0;

    while (line[pidx] == ' ') pidx++;
    if (line[pidx] == '-') { neg = 1; pidx++; }
    else if (line[pidx] == '+') { pidx++; }

    while (line[pidx] >= '0' && line[pidx] <= '9') {
        if (++digits > 6) return 0;
        v = (v * 10UL) + (line[pidx] - '0');
        pidx++;
        got = 1;
    }

    if ((line[pidx] != ' ' && line[pidx] != 0) || !got || v > (unsigned long)MAX_STEPS)
        return 0;

    pval = neg ? -(long)v : (long)v;
    return 1;
}

void process() {
    char cmd, ok;
    long dx, dy;

    if (line_invalid) {
        UART1_Write_Text("ERR\r\n");
        return;
    }

    cmd = line[0];
    ok = 0;

    if (line[1] == 0) {
        if (cmd == 'U') { set_pen(0); ok = 1; }
        else if (cmd == 'D') { set_pen(1); ok = 1; }
        else if (cmd == 'H') { ok = do_home(); }
        else if (cmd == 'L') {
            UART1_Write_Text("X=");
            UART1_Write(LIM_X ? '1' : '0');
            UART1_Write_Text(" Y=");
            UART1_Write(LIM_Y ? '1' : '0');
            UART1_Write_Text("\r\n");
            ok = 1;
        }
    } else if (cmd == 'M' && line[1] == ' ') {
        pidx = 2;
        if (parse_long()) {
            dx = pval;
            if (parse_long()) {
                dy = pval;
                while (line[pidx] == ' ') pidx++;
                if (line[pidx] == 0) ok = move_rel(dx, dy);
            }
        }
    }

    UART1_Write_Text(ok ? "OK\r\n" : "ERR\r\n");
}

void main() {
    ADCON1 = 0x07;

    TRISA = 0xFF;
    TRISB = 0b11000000;
    TRISC = 0b10000000;
    TRISD = 0xFF;

    OPTION_REG.F7 = 1;

    PORTB = 0;
    PORTC = 0;
    MOTOR_EN = 0;

    UART1_Init(9600);
    Delay_ms(100);

    pen_ticks = PEN_UP_US * TICKS_PER_US;
    servo_high = 0;

    T1CON = 0x00;
    TMR1H = 0xFF;
    TMR1L = 0x00;

    PIR1.TMR1IF = 0;
    T1CON = 0x01;
    PIE1.TMR1IE = 1;
    INTCON.PEIE = 1;
    INTCON.GIE = 1;

    while (1) {
        read_line();
        process();
    }
}