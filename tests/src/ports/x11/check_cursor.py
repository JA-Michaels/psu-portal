"""Check the actual X11 cursor image using XFixes on a private Xvfb server."""
import ctypes as C
import hashlib
from pathlib import Path
import sys
import time


class CursorImage(C.Structure):
    _fields_ = [("x", C.c_short), ("y", C.c_short),
                ("width", C.c_ushort), ("height", C.c_ushort),
                ("xhot", C.c_ushort), ("yhot", C.c_ushort),
                ("serial", C.c_ulong), ("pixels", C.POINTER(C.c_ulong))]


xlib = C.CDLL("libX11.so.6")
fixes = C.CDLL("libXfixes.so.3")
xlib.XOpenDisplay.argtypes = [C.c_char_p]
xlib.XOpenDisplay.restype = C.c_void_p
xlib.XCloseDisplay.argtypes = [C.c_void_p]
xlib.XFree.argtypes = [C.c_void_p]
fixes.XFixesGetCursorImage.argtypes = [C.c_void_p]
fixes.XFixesGetCursorImage.restype = C.POINTER(CursorImage)


def snapshot(display):
    p = fixes.XFixesGetCursorImage(display)
    if not p:
        raise RuntimeError("XFixesGetCursorImage failed")
    try:
        c = p.contents
        pixels = [c.pixels[i] & 0xFFFFFFFF for i in range(c.width * c.height)]
        visible = any(pixel >> 24 for pixel in pixels)
        signature = hashlib.sha256(repr((c.width, c.height, c.xhot, c.yhot,
                                         pixels)).encode()).hexdigest()
        return visible, signature
    finally:
        xlib.XFree(C.cast(p, C.c_void_p))


def main():
    mode = sys.argv[1]
    baseline = Path("obj/x11/portal_cursor_baseline.sha256")
    baseline.parent.mkdir(parents=True, exist_ok=True)
    previous = baseline.read_text() if mode == "different" else None
    display = xlib.XOpenDisplay(None)
    if not display:
        raise RuntimeError("No display")
    try:
        for _ in range(40):
            visible, signature = snapshot(display)
            if mode == "capture" and visible:
                baseline.write_text(signature)
                return
            if mode == "different" and visible and signature != previous:
                return
            if mode == "hidden" and not visible:
                return
            time.sleep(0.025)
        raise AssertionError(f"Cursor check {mode} failed")
    finally:
        xlib.XCloseDisplay(display)


if __name__ == "__main__":
    main()
