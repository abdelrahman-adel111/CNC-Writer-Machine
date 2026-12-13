"""
CNC Writing Machine - pyserial sender
Install:  pip install pyserial
Protocol: ASCII commands ending with '\n'; the PIC replies "OK" or "ERR".
"""
import time
import serial


class CNCError(Exception):
    pass


class CNCSender:
    def __init__(self, port, baud=9600, timeout=60.0):
        # timeout must be longer than the slowest move (e.g. 10000 steps ~ 10 s)
        self.ser = serial.Serial(port, baud, bytesize=8, parity="N",
                                 stopbits=1, timeout=timeout)
        time.sleep(0.5)
        self.ser.reset_input_buffer()

    def send(self, command):
        """Send one command, wait for OK/ERR. Returns True on OK."""
        self.ser.write((command.strip() + "\n").encode("ascii"))
        reply = self.ser.readline().decode("ascii", errors="ignore").strip()
        if reply == "OK":
            return True
        if reply == "ERR":
            raise CNCError("PIC rejected command: %r" % command)
        raise CNCError("No/unknown reply to %r: %r" % (command, reply))

    def pen_up(self):
        return self.send("U")

    def pen_down(self):
        return self.send("D")

    def move(self, dx, dy):
        return self.send("M %d %d" % (dx, dy))

    def home(self):
        return self.send("H")

    def close(self):
        self.ser.close()


if __name__ == "__main__":
    cnc = CNCSender("COM3")          # change to your port (Proteus: the paired virtual port)
    try:
        cnc.home()
        cnc.pen_up()
        cnc.move(400, 0)             # go to start
        cnc.pen_down()
        for dx, dy in [(400, 0), (0, 400), (-400, 0), (0, -400)]:   # draw a square
            cnc.move(dx, dy)
        cnc.pen_up()
        cnc.move(-400, 0)
        print("Done")
    except CNCError as e:
        print("Error:", e)
    finally:
        cnc.close()