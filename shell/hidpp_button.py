#!/usr/bin/env python3
"""Divert one Logitech mouse button over HID++ 2.0 and print down / up / lost.

Usage: hidpp_button.py VENDOR:PRODUCT auto|0xCID|list

Bluetooth only: receivers address their devices differently. The diversion is temporary: the mouse goes
back to normal when this exits or the mouse reconnects.
"""
import ctypes, glob, os, select, signal, struct, sys, time

PREFERRED = (0x00FD, 0x00C4)  # DPI switch, SmartShift
SW_ID = 0x0A
REPROG_CONTROLS = 0x1B04
DIVERTABLE = 0x20


def log(*a):
    print(*a, file=sys.stderr, flush=True)


def emit(word):
    print(word, flush=True)


def find(device):
    vendor, product = (int(x, 16) for x in device.split(":"))
    hid_id = f"HID_ID=0005:{vendor:08X}:{product:08X}"
    for path in sorted(glob.glob("/sys/class/hidraw/hidraw*")):
        try:
            with open(path + "/device/uevent") as f:
                if hid_id in f.read().upper():
                    return "/dev/" + os.path.basename(path)
        except OSError:
            pass


class Mouse:
    def __init__(self, path):
        self.fd = os.open(path, os.O_RDWR | os.O_NONBLOCK)
        self.feature = self.call(0, 0, struct.pack(">H", REPROG_CONTROLS))[0]
        if not self.feature:
            raise RuntimeError("mouse does not support button diversion")

    def read(self, timeout):
        ready, _, _ = select.select([self.fd], [], [], timeout)
        return os.read(self.fd, 64) if ready else None

    def call(self, feature, fn, params=b""):
        tag = fn << 4 | SW_ID
        os.write(self.fd, (bytes([0x11, 0xFF, feature, tag]) + params).ljust(20, b"\0"))
        end = time.monotonic() + 3
        while (left := end - time.monotonic()) > 0:
            r = self.read(left)
            if not r or r[0] not in (0x10, 0x11):
                continue
            if r[2] == feature and r[3] == tag:
                return r[4:]
            if r[2] in (0x8F, 0xFF) and r[3] == feature and r[4] == tag:
                raise RuntimeError(f"HID++ error {r[5]:#x}")
        raise TimeoutError("mouse did not answer")

    def controls(self):
        out = {}
        for i in range(self.call(self.feature, 0)[0]):
            cid, _task, flags = struct.unpack(">HHB", self.call(self.feature, 1, bytes([i]))[:5])
            out[cid] = bool(flags & DIVERTABLE)
        return out

    def divert(self, cid, on):
        self.call(self.feature, 3, struct.pack(">HB", cid, 0x03 if on else 0x02))


def pick(controls, wanted):
    if wanted != "auto":
        cid = int(wanted, 0)
        if controls.get(cid):
            return cid
        raise RuntimeError(f"button {wanted} cannot be diverted")
    for cid in PREFERRED:
        if controls.get(cid):
            return cid
    raise RuntimeError("no known button; set \"button\" in config.json to one listed above")


def session(path, wanted):
    m = Mouse(path)
    cid = None
    down = False
    try:
        controls = m.controls()
        log("buttons:", ", ".join(f"{c:#06x}{'' if d else ' (fixed)'}" for c, d in controls.items()))
        if wanted == "list":
            emit("buttons " + " ".join(f"{c:#06x}" for c, d in controls.items() if d))
            return
        cid = pick(controls, wanted)
        m.divert(cid, True)
        log(f"listening to {cid:#06x} on {path}")
        while True:
            r = m.read(None)
            if not r or r[0] != 0x11 or r[2] != m.feature or r[3] != 0:
                continue
            now = cid in struct.unpack(">4H", r[4:12])
            if now != down:
                down = now
                emit("down" if down else "up")
    finally:
        if down:
            emit("lost")
        try:
            if cid is not None:
                m.divert(cid, False)
        except Exception:
            pass
        os.close(m.fd)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    device, wanted = sys.argv[1:]
    if wanted == "list":
        global SW_ID
        SW_ID = 0x0B  # tell our replies from those of a running listener
    ctypes.CDLL(None).prctl(1, signal.SIGTERM)  # end with the parent
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    last = None
    while True:
        path = None
        try:
            path = find(device)
            if path:
                session(path, wanted)
                return  # only "list" gets here
            msg = "mouse not connected"
        except BrokenPipeError:
            return
        except PermissionError:
            msg = f"no access to {path}: install the udev rule"
        except (OSError, RuntimeError, ValueError, IndexError) as e:
            msg = f"{type(e).__name__}: {e}"
        if msg != last:
            log(msg)
            last = msg
        if wanted == "list":
            sys.exit(1)
        time.sleep(2)


if __name__ == "__main__":
    main()
