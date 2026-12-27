"""Check each editable ASE frame against its corresponding PNG strip."""
from pathlib import Path
from struct import unpack_from as unpack
import zlib
from PIL import Image
root = Path(__file__).resolve().parents[1] / 'art'
for f in sorted(root.glob('*.aseprite')):
    b = f.read_bytes()
    total, tag, count, w, h, depth = unpack('<I5H', b)
    assert (total, tag, depth) == (len(b), 0xA5E0, 32), f
    png = Image.open(f.with_suffix('.png')).convert('RGBA')
    assert png.size == (w*count, h)
    pos = 128
    for j in range(count):
        size, magic, chunks = unpack('<IHH', b, pos)
        assert magic == 0xF1FA
        end, k = pos + size, pos + 16
        rendered = 0
        for _ in range(chunks):
            size, kind = unpack('<IH', b, k)
            if kind == 0x2005:
                layer, x, y, alpha, cel_kind = unpack('<HhhBH', b, k + 6)
                cw, ch = unpack('<HH', b, k+22)
                assert (layer,x,y,alpha,cel_kind,cw,ch) == (0,0,0,255,2,w,h)
                assert zlib.decompress(b[k+26:k+size]) == png.crop((j*w,0,(j+1)*w,h)).tobytes()
                rendered += 1
            k += size
        assert k == end and rendered == 1
        pos = end
    assert pos == len(b)
    print(f'{f.name}: {count} frame(s) match PNG')
