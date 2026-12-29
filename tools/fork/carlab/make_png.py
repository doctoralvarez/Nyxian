# make_png.py: a 1024x1024 test icon (solid color with a white square) without PIL
import sys, zlib, struct
path, r, g, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
w = h = 1024
rows = []
for y in range(h):
    row = bytearray([0])
    inside_y = 312 <= y < 712
    for x in range(w):
        if inside_y and 312 <= x < 712:
            row += bytes([255, 255, 255])
        else:
            row += bytes([r, g, b])
    rows.append(bytes(row))
raw = b"".join(rows)
def chunk(t, d):
    c = struct.pack(">I", len(d)) + t + d
    return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
open(path, "wb").write(png)
