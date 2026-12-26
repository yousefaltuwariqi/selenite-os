#!/usr/bin/env python3
"""Writes a tiny 64-bit Windows program (a message box) byte by byte, to test .exe support without downloading one."""
import struct, sys
RVA, FA = 0x1000, 0x200
title, text = b"Selenite\0", b"Hello from a Windows program!\0"
d = bytearray(0x400); code = 0x200                    # imports and data first, code at +0x200
def put(o, b): d[o:o+len(b)] = b
# import directory: user32.MessageBoxA, kernel32.ExitProcess
for i, (ilt, name, iat) in enumerate(((0x60, 0xA0, 0x40), (0x70, 0xB0, 0x50))): put(i*20, struct.pack("<5I", RVA+ilt, 0, 0, RVA+name, RVA+iat))
for t in (0x40, 0x60): put(t, struct.pack("<2Q", RVA+0xC0, 0))
for t in (0x50, 0x70): put(t, struct.pack("<2Q", RVA+0xD0, 0))
put(0xA0, b"user32.dll\0"); put(0xB0, b"kernel32.dll\0"); put(0xC0, b"\0\0MessageBoxA\0"); put(0xD0, b"\0\0ExitProcess\0"); put(0x100, title); put(0x120, text)
rip = lambda at, size, target: struct.pack("<i", target - (at + size))
c = b"\x48\x83\xec\x28" + b"\x31\xc9"; p = code + len(c)
c += b"\x48\x8d\x15" + rip(p, 7, 0x120); p += 7
c += b"\x4c\x8d\x05" + rip(p, 7, 0x100); p += 7
c += b"\x45\x31\xc9"; p += 3
c += b"\xff\x15" + rip(p, 6, 0x40); p += 6
c += b"\x31\xc9"; p += 2
c += b"\xff\x15" + rip(p, 6, 0x50)
put(code, c)
dos = b"MZ" + bytes(58) + struct.pack("<I", 0x40)
coff = b"PE\0\0" + struct.pack("<HHIIIHH", 0x8664, 1, 0, 0, 0, 0xF0, 0x22)
opt = struct.pack("<HBBIIIII", 0x20B, 14, 0, 0x400, 0, 0, RVA+code, RVA) + struct.pack("<QII6H4I2H4Q2I", 0x140000000, 0x1000, FA, 6, 0, 0, 0, 6, 0, 0, 0x2000, FA, 0, 2, 0x100, 0x100000, 0x1000, 0x100000, 0x1000, 0, 16)
dirs = bytearray(128); dirs[8:16] = struct.pack("<II", RVA, 40); dirs[96:104] = struct.pack("<II", RVA+0x40, 0x20)
sec = b".text\0\0\0" + struct.pack("<6I2HI", 0x400, RVA, 0x400, FA, 0, 0, 0, 0, 0xE0000060)
h = dos + coff + opt + dirs + sec
open(sys.argv[1], "wb").write(h + bytes(FA - len(h)) + d)
