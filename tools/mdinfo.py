# SPDX-License-Identifier: LGPL-2.1-or-later
"""Print exception code/address/module from a Windows minidump."""
import struct, sys
def rd(f, off, fmt):
    f.seek(off); return struct.unpack(fmt, f.read(struct.calcsize(fmt)))
for path in sys.argv[1:]:
    with open(path, 'rb') as f:
        sig, ver, nstreams, diroff = rd(f, 0, '<4sIII')
        streams = {}
        for i in range(nstreams):
            t, size, rva = rd(f, diroff + 12*i, '<III'); streams[t] = (size, rva)
        mods = []
        if 4 in streams:
            _, rva = streams[4]; (n,) = rd(f, rva, '<I')
            for i in range(n):
                base, size, _, _, namerva = rd(f, rva + 4 + 108*i, '<QIIII')
                (ln,) = rd(f, namerva, '<I'); f.seek(namerva+4)
                mods.append((base, size, f.read(ln).decode('utf-16-le').split('\\')[-1]))
        exe = mods[0][2] if mods else '?'
        if 6 not in streams:
            print(path.split('/')[-1], exe, 'no exception stream'); continue
        _, rva = streams[6]
        tid, _ = rd(f, rva, '<II')
        code, flags, rec, addr, nparams = rd(f, rva+8, '<IIQQI')
        f.seek(rva+8+4+4+8+8+4+4); params = struct.unpack('<15Q', f.read(120))[:nparams]
        m = next((f"{n}+0x{addr-b:x}" for b, s, n in mods if b <= addr < b+s), '?')
        print(f"{path.split('/')[-1][:8]} proc={exe} code=0x{code:08x} at {m} params={[hex(p) for p in params]}")
