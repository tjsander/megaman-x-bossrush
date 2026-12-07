"""Minimal reader and writer for indexed-colour (palette) PNG files, standard library only.

read(path)  -> (width, height, pixels, palette): pixels is a list of rows of palette indices,
               palette a list of (r, g, b). Accepts bit depths 1, 2, 4 and 8, non-interlaced.
write(path, width, height, pixels, palette): writes an 8-bit indexed PNG; palette index 0 is
               marked transparent (tRNS), as Aseprite expects for indexed sprites.
"""
import struct, zlib

SIG = b"\x89PNG\r\n\x1a\n"


class PngError(Exception):
    pass


def _chunks(data):
    if not data.startswith(SIG):
        raise PngError("not a PNG file")
    pos = len(SIG)
    while pos + 8 <= len(data):
        n, tag = struct.unpack_from(">I4s", data, pos)
        yield tag, data[pos + 8:pos + 8 + n]
        pos += 12 + n
        if tag == b"IEND":
            break


def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if pa <= pb and pa <= pc else (b if pb <= pc else c)


def read(path):
    ihdr, plte, idat = None, b"", bytearray()
    for tag, body in _chunks(open(path, "rb").read()):
        if tag == b"IHDR":
            ihdr = struct.unpack(">IIBBBBB", body)
        elif tag == b"PLTE":
            plte = body
        elif tag == b"IDAT":
            idat += body
    if ihdr is None:
        raise PngError("no IHDR chunk")
    w, h, depth, ctype, _, _, interlace = ihdr
    if ctype != 3:
        raise PngError("the PNG is not indexed colour: in Aseprite use Sprite > Color Mode > Indexed, then save as PNG")
    if interlace:
        raise PngError("interlaced PNGs aren't supported: save without interlacing")
    stride = (w * depth + 7) // 8
    raw = zlib.decompress(bytes(idat))
    rows, prev, pos = [], bytearray(stride), 0
    for _ in range(h):
        f, line = raw[pos], bytearray(raw[pos + 1:pos + 1 + stride])
        pos += 1 + stride
        for i in range(stride):
            a = line[i - 1] if i else 0
            b, c = prev[i], (prev[i - 1] if i else 0)
            line[i] = (line[i] + (0, a, b, (a + b) // 2, _paeth(a, b, c))[f]) & 0xFF
        per = 8 // depth if depth < 8 else 1
        mask = (1 << depth) - 1
        px = []
        for x in range(w):
            if depth == 8:
                px.append(line[x])
            else:
                byte = line[x // per]
                shift = 8 - depth * (x % per + 1)
                px.append(byte >> shift & mask)
        rows.append(px)
        prev = line
    palette = [tuple(plte[i:i + 3]) for i in range(0, len(plte) - 2, 3)]
    return w, h, rows, palette


def write(path, w, h, pixels, palette):
    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body) & 0xFFFFFFFF)
    raw = b"".join(b"\x00" + bytes(row) for row in pixels)
    data = (SIG + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 3, 0, 0, 0))
            + chunk(b"PLTE", b"".join(bytes(c) for c in palette))
            + chunk(b"tRNS", b"\x00")
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    open(path, "wb").write(data)
