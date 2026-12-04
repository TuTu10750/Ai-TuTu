#!/usr/bin/env python3
"""移除 Mach-O 的 LC_CODE_SIGNATURE 段，供 ldid 重新签名。
ldid 在文件已被修改（dylibify 等）后无法直接重签，会 assert 失败。"""
import struct
import sys

def strip(path):
    with open(path, "rb") as f:
        b = bytearray(f.read())
    magic = struct.unpack_from("<I", b, 0)[0]
    if magic != 0xFEEDFACF:
        raise SystemExit(f"{path}: not 64-bit Mach-O")
    ncmds, sizeofcmds = struct.unpack_from("<II", b, 16)
    off = 32
    found = None
    for i in range(ncmds):
        cmd, size = struct.unpack_from("<II", b, off)
        if cmd == 0x1D:  # LC_CODE_SIGNATURE
            found = off
            break
        off += size
    if found is None:
        return False
    dataoff, datasize = struct.unpack_from("<II", b, found + 8)
    # 截断签名数据：截到 dataoff，而不是 dataoff+datasize


    if dataoff and dataoff <= len(b):
        b = b[:dataoff]
    # 移除该 load command
    rest = b[found + size:]
    b[found:found + len(rest)] = rest
    new_sizeofcmds = sizeofcmds - size
    struct.pack_into("<II", b, 16, ncmds - 1, new_sizeofcmds)
    # 修正 __LINKEDIT 大小
    off = 32
    for _ in range(ncmds - 1):
        cmd, sz = struct.unpack_from("<II", b, off)
        if cmd == 0x19:
            segname = b[off + 8: off + 24].split(b"\0")[0]
            if segname == b"__LINKEDIT":
                fileoff = struct.unpack_from("<Q", b, off + 40)[0]
                filesize = len(b) - fileoff
                struct.pack_into("<Q", b, off + 48, filesize)
        off += sz
    with open(path, "wb") as f:
        f.write(b)
    return True

if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(("stripped " if strip(p) else "no signature ") + p)