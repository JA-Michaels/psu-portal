#!/usr/bin/env python3
"""Send a WM_DELETE_WINDOW request to an X11 window (including under Xvfb)."""
import ctypes as C
import sys


class ClientData(C.Union):
    _fields_ = [("b", C.c_char * 20), ("s", C.c_short * 10),
                ("l", C.c_long * 5)]


class ClientMessage(C.Structure):
    _fields_ = [("type", C.c_int), ("serial", C.c_ulong),
                ("send_event", C.c_int), ("display", C.c_void_p),
                ("window", C.c_ulong), ("message_type", C.c_ulong),
                ("format", C.c_int), ("data", ClientData)]


class XEvent(C.Union):
    _fields_ = [("xclient", ClientMessage), ("pad", C.c_long * 24)]


def main(window):
    x11 = C.CDLL("libX11.so.6")
    x11.XOpenDisplay.argtypes = [C.c_char_p]
    x11.XOpenDisplay.restype = C.c_void_p
    x11.XCloseDisplay.argtypes = [C.c_void_p]
    x11.XCloseDisplay.restype = C.c_int
    x11.XInternAtom.argtypes = [C.c_void_p, C.c_char_p, C.c_int]
    x11.XInternAtom.restype = C.c_ulong
    x11.XGetWMProtocols.argtypes = [C.c_void_p, C.c_ulong,
                                    C.POINTER(C.POINTER(C.c_ulong)),
                                    C.POINTER(C.c_int)]
    x11.XGetWMProtocols.restype = C.c_int
    x11.XFree.argtypes = [C.c_void_p]
    x11.XFree.restype = C.c_int
    x11.XSendEvent.argtypes = [C.c_void_p, C.c_ulong, C.c_int,
                              C.c_long, C.POINTER(XEvent)]
    x11.XSendEvent.restype = C.c_int
    x11.XSync.argtypes = [C.c_void_p, C.c_int]
    x11.XSync.restype = C.c_int

    display = x11.XOpenDisplay(None)
    if not display:
        raise RuntimeError("Cannot open X display")
    try:
        protocols = x11.XInternAtom(display, b"WM_PROTOCOLS", 1)
        delete = x11.XInternAtom(display, b"WM_DELETE_WINDOW", 1)
        if not protocols or not delete:
            raise RuntimeError("WM protocol atoms unavailable")
        supported = C.POINTER(C.c_ulong)()
        count = C.c_int()
        if not x11.XGetWMProtocols(display, window, C.byref(supported),
                                    C.byref(count)):
            raise RuntimeError("Window did not register WM_PROTOCOLS")
        try:
            if not any(supported[i] == delete for i in range(count.value)):
                raise RuntimeError("Window did not register WM_DELETE_WINDOW")
        finally:
            if supported:
                x11.XFree(C.cast(supported, C.c_void_p))

        event = XEvent()
        event.xclient.type = 33  # ClientMessage
        event.xclient.display = display
        event.xclient.window = window
        event.xclient.message_type = protocols
        event.xclient.format = 32
        event.xclient.data.l[0] = delete
        event.xclient.data.l[1] = 0  # CurrentTime
        if not x11.XSendEvent(display, window, 0, 0, C.byref(event)):
            raise RuntimeError("XSendEvent failed")
        x11.XSync(display, 0)
    finally:
        x11.XCloseDisplay(display)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: send_close.py WINDOW_ID")
    main(int(sys.argv[1], 0))
