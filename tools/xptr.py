# SPDX-License-Identifier: LGPL-2.1-or-later
import ctypes as C
x=C.cdll.LoadLibrary("libX11.so.6"); x.XOpenDisplay.restype=C.c_void_p; x.XOpenDisplay.argtypes=[C.c_char_p]
d=x.XOpenDisplay(b":0"); x.XDefaultRootWindow.restype=C.c_ulong; x.XDefaultRootWindow.argtypes=[C.c_void_p]
r=x.XDefaultRootWindow(d)
a=[C.c_ulong(),C.c_ulong(),C.c_int(),C.c_int(),C.c_int(),C.c_int(),C.c_uint()]
x.XQueryPointer.argtypes=[C.c_void_p,C.c_ulong]+[C.c_void_p]*7
x.XQueryPointer(d,r,*[C.byref(v) for v in a]); print("root pointer", a[2].value, a[3].value)
x.XDisplayWidth.argtypes=[C.c_void_p,C.c_int]; x.XDisplayHeight.argtypes=[C.c_void_p,C.c_int]
print("root size", x.XDisplayWidth(d,0), x.XDisplayHeight(d,0))
