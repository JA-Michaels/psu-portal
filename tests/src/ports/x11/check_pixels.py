"""Read pixels from an existing X11 window. Test fixture only; no PAL changes."""
import ctypes as C
import subprocess
import sys
import time

x = C.CDLL("libX11.so.6")
x.XOpenDisplay.argtypes = [C.c_char_p]
x.XOpenDisplay.restype = C.c_void_p
x.XCloseDisplay.argtypes = [C.c_void_p]
x.XGetImage.argtypes = [C.c_void_p, C.c_ulong, C.c_int, C.c_int,
                       C.c_uint, C.c_uint, C.c_ulong, C.c_int]
x.XGetImage.restype = C.c_void_p
x.XGetPixel.argtypes = [C.c_void_p, C.c_int, C.c_int]
x.XGetPixel.restype = C.c_ulong
x.XDestroyImage.argtypes = [C.c_void_p]


def main():
    title, *samples = sys.argv[1:]
    window = int(subprocess.check_output(
        ["xdotool", "search", "--onlyvisible", "--name", "^" + title + "$"]
    ).splitlines()[0])
    display = x.XOpenDisplay(None)
    if not display:
        raise RuntimeError("No X11 display")
    expected = [(int(a), int(b), int(c, 16))
                for a, b, c in (item.split(",") for item in samples)]
    try:
        # Independent X connection: wait briefly for PAL's flushed requests.
        for attempt in range(20):
            observed = []
            for px, py, color in expected:
                image = x.XGetImage(display, window, px, py, 1, 1,
                                    C.c_ulong(-1).value, 2)
                if not image:
                    raise RuntimeError("XGetImage failed")
                try:
                    actual = x.XGetPixel(image, 0, 0) & 0xFFFFFF
                finally:
                    x.XDestroyImage(image)
                observed.append((px, py, actual))
            if observed == expected:
                return
            time.sleep(0.025)
        raise AssertionError(f"Expected {expected}; observed {observed}")
    finally:
        x.XCloseDisplay(display)


if __name__ == "__main__":
    main()
