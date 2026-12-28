#!/usr/bin/python3 -I
"""Draws the three cursor themes and the window icon into ~/.local/share/icons (or the folder given).
Run by the installer. Everything is generated here; nothing is downloaded."""
import math, os, struct, sys
base = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/.local/share/icons')

# ---- pixel cursors, twelve by twelve
out = base + '/Mosslight'
C = {'k': 0xff1a1420, 'w': 0xfffff6dc, 'a': 0xffffc857, 'g': 0xff7ddc8c, 'r': 0xfff0705a}
arrow = ["k...........","kk..........","kwk.........","kwwk........","kwwwk.......","kwwwwk......","kwwwwwk.....","kwwwwwwk....","kwwwwkkkk...","kwkkaak.....","kk.kaak.....","....kk......"]
hand = ["....kk......","...kwwk.....","...kwwk.....","...kwwkkk...","...kwwkwwkk.",".kkkwwwwwwwk","kwwkwwwwwwwk","kwwwwwwwwwwk",".kwwwwwwwwwk","..kwwwwwwwk.","...kaaaaak..","...kkkkkkk.."]
text = ["..kkkkkkk...","..kwwwwwk...","..kkkwkkk...","....kwk.....","....kwk.....","....kwk.....","....kwk.....","....kwk.....","....kwk.....","..kkkwkkk...","..kwwwwwk...","..kkkkkkk..."]
wait = ["..kkkkkkkk..","..kaaaaaak..","...kwwwwk...","...kwggwk...","....kggk....",".....kk.....","....kwgk....","...kwwgwk...","...kwggwk...","...kggggk...","..kaaaaaak..","..kkkkkkkk.."]
move = [".....kk.....","....kwwk....","...kwwwwk...","..kkkwwkkk..",".kwkkwwkkwk.","kwwwwwwwwwwk","kwwwwwwwwwwk",".kwkkwwkkwk.","..kkkwwkkk..","...kwwwwk...","....kwwk....",".....kk....."]
ew = ["............","............","...k....k...","..kk....kk..",".kwkkkkkkwk.","kwwwwwwwwwwk","kwwwwwwwwwwk",".kwkkkkkkwk.","..kk....kk..","...k....k...","............","............"]
ns = [''.join(r[i] for r in ew) for i in range(12)]
nwse = ["kkkkkk......","kwwwk.......","kwwk........","kwwwk.......","kwkwwk......","kk.kwwk.....",".....kwwk.kk","......kwwkwk",".......kwwwk","........kwwk",".......kwwwk","......kkkkkk"]
nesw = [r[::-1] for r in nwse]
no = ["...kkkkkk...",".kkrrrrrrkk.",".krrkkkkrrk.","krrrrk..krrk","krkrrrk.krrk","krk.krrkkrrk","krk..krrrkrk","krrk..krrrrk","krrk...krrrk",".krrkkkkrrk.",".kkrrrrrrkk.","...kkkkkk..."]
no = [r[:12].ljust(12, '.') for r in no]
cross = ["....kkkk....","....kwwk....","....kwwk....","....kwwk....","kkkkkwwkkkkk","kwwwwaawwwwk","kwwwwaawwwwk","kkkkkwwkkkkk","....kwwk....","....kwwk....","....kwwk....","....kkkk...."]
S = [(arrow, 0, 0, 'default left_ptr arrow top_left_arrow context-menu dnd-copy copy alias'), (hand, 4, 0, 'pointer hand hand1 hand2 pointing_hand grab openhand'), (text, 5, 6, 'text xterm ibeam vertical-text'),
     (wait, 6, 6, 'wait watch progress left_ptr_watch half-busy'), (move, 6, 6, 'move all-scroll fleur grabbing closedhand size_all dnd-move'),
     (ew, 6, 6, 'ew-resize e-resize w-resize col-resize sb_h_double_arrow left_side right_side size_hor h_double_arrow'), (ns, 6, 6, 'ns-resize n-resize s-resize row-resize sb_v_double_arrow top_side bottom_side size_ver v_double_arrow'),
     (nwse, 6, 6, 'nwse-resize nw-resize se-resize top_left_corner bottom_right_corner size_fdiag'), (nesw, 6, 6, 'nesw-resize ne-resize sw-resize top_right_corner bottom_left_corner size_bdiag'),
     (no, 6, 6, 'not-allowed no-drop crossed_circle forbidden dnd-none'), (cross, 6, 6, 'crosshair cross cell tcross')]
os.makedirs(out + '/cursors', exist_ok=True)
with open(out + '/index.theme', 'w') as f: f.write('[Icon Theme]\nName=Mosslight\nComment=Original pixel cursors\nInherits=Adwaita\n')
for art, hx, hy, names in S:
    assert len(art) == 12 and all(len(r) == 12 for r in art), names
    ims = []
    for sz in (24, 36, 48):
        u = sz // 12
        px = b''.join(struct.pack('<I', C.get(art[y // u][x // u], 0)) for y in range(sz) for x in range(sz))
        ims.append((sz, struct.pack('<9I', 36, 0xfffd0002, sz, 1, sz, sz, hx * u, hy * u, 50) + px))
    blob = struct.pack('<4sIII', b'Xcur', 16, 0x10000, len(ims)); pos = 16 + 12 * len(ims)
    for sz, b in ims: blob += struct.pack('<III', 0xfffd0002, sz, pos); pos += len(b)
    names = names.split()
    with open(f'{out}/cursors/{names[0]}', 'wb') as f: f.write(blob + b''.join(b for _, b in ims))
    for n in names[1:]:
        p = f'{out}/cursors/{n}'
        if os.path.lexists(p): os.unlink(p)
        os.symlink(names[0], p)
# ---- smooth cursors on a 24-unit grid: polygon, hotspot, colours
def arc(cx, cy, r, a, b, n=8): return [(cx + r * math.cos(math.radians(a + (b - a) * i / n)), cy + r * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]
def rot(p, d): c, s = math.cos(math.radians(d)), math.sin(math.radians(d)); return [(12 + (x - 12) * c - (y - 12) * s, 12 + (x - 12) * s + (y - 12) * c) for x, y in p]
CREAM, GOLD, DARK, RED = (255, 248, 230), (255, 200, 90), (52, 36, 44), (238, 108, 92)
arrow = [([(3, 2.5), (3, 18.5), (7.2, 14.8), (10, 20.6), (12.8, 19.3), (10.1, 13.7), (15.6, 13.4)], CREAM)]
hand = [([*arc(9.6, 4.2, 1.7, 180, 360), (11.3, 9.6), *arc(12.9, 10, 1.6, 200, 350), *arc(16, 11, 1.6, 200, 350), *arc(18.8, 12.6, 1.5, 210, 360), (20.2, 16), *arc(15.4, 17.6, 4.6, 0, 90), (11.6, 22.2), *arc(5.6, 14.4, 1.9, 130, 260), (7.9, 14)], CREAM), ([(8.6, 20.2), (18.6, 20.2), (17.6, 22.4), (9.6, 22.4)], GOLD)]
beam = [([(8, 3), (12, 4.2), (16, 3), (16, 5.2), (13.1, 6.2), (13.1, 17.8), (16, 18.8), (16, 21), (12, 19.8), (8, 21), (8, 18.8), (10.9, 17.8), (10.9, 6.2), (8, 5.2)], CREAM)]
two = [(2, 12), (7, 7), (7, 10.6), (17, 10.6), (17, 7), (22, 12), (17, 17), (17, 13.4), (7, 13.4), (7, 17)]
move = [([(12, 1.5), (15.6, 5.6), (13.4, 5.6), (13.4, 10.6), (18.4, 10.6), (18.4, 8.4), (22.5, 12), (18.4, 15.6), (18.4, 13.4), (13.4, 13.4), (13.4, 18.4), (15.6, 18.4), (12, 22.5), (8.4, 18.4), (10.6, 18.4), (10.6, 13.4), (5.6, 13.4), (5.6, 15.6), (1.5, 12), (5.6, 8.4), (5.6, 10.6), (10.6, 10.6), (10.6, 5.6), (8.4, 5.6)], CREAM)]
glass = [([(6, 2.5), (18, 2.5), (17, 7), (13.2, 12), (17, 17), (18, 21.5), (6, 21.5), (7, 17), (10.8, 12), (7, 7)], CREAM), ([(8.4, 19.6), (12, 15.6), (15.6, 19.6)], GOLD), ([(9.4, 7), (14.6, 7), (12, 10.4)], GOLD)]
no = [(arc(12, 12, 9, 0, 360, 28), RED), (rot([(6.6, 10.6), (17.4, 10.6), (17.4, 13.4), (6.6, 13.4)], 45), CREAM)]
cross = [([(10.9, 2), (13.1, 2), (13.1, 10.9), (22, 10.9), (22, 13.1), (13.1, 13.1), (13.1, 22), (10.9, 22), (10.9, 13.1), (2, 13.1), (2, 10.9), (10.9, 10.9)], CREAM)]
CUR = [(arrow, 3, 2.5, 'default left_ptr arrow top_left_arrow context-menu dnd-copy copy alias'), (hand, 9.6, 2.5, 'pointer hand hand1 hand2 pointing_hand grab openhand'), (beam, 12, 12, 'text xterm ibeam vertical-text'), (glass, 12, 12, 'wait watch progress left_ptr_watch half-busy'), (move, 12, 12, 'move all-scroll fleur grabbing closedhand size_all dnd-move'),
       ([(two, CREAM)], 12, 12, 'ew-resize e-resize w-resize col-resize sb_h_double_arrow left_side right_side size_hor h_double_arrow'), ([(rot(two, 90), CREAM)], 12, 12, 'ns-resize n-resize s-resize row-resize sb_v_double_arrow top_side bottom_side size_ver v_double_arrow'),
       ([(rot(two, 45), CREAM)], 12, 12, 'nwse-resize nw-resize se-resize top_left_corner bottom_right_corner size_fdiag'), ([(rot(two, 135), CREAM)], 12, 12, 'nesw-resize ne-resize sw-resize top_right_corner bottom_left_corner size_bdiag'), (no, 12, 12, 'not-allowed no-drop crossed_circle forbidden dnd-none'), (cross, 12, 12, 'crosshair cross cell tcross')]
def inside(p, x, y):
    c = False
    for (x1, y1), (x2, y2) in zip(p, p[1:] + p[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1: c = not c
    return c
def dist(p, x, y):
    m = 1e9
    for (x1, y1), (x2, y2) in zip(p, p[1:] + p[:1]):
        dx, dy = x2 - x1, y2 - y1; t = max(0, min(1, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy or 1))); m = min(m, (x - x1 - t * dx) ** 2 + (y - y1 - t * dy) ** 2)
    return m
def shade(shapes, x, y):
    col = None
    for i, (p, c) in enumerate(shapes):
        if inside(p, x, y): col = c
        elif i == 0 and dist(p, x, y) < 1.7: col = DARK
    return col
def metal(shapes, x, y, c):
    # brushed steel with a bright and a dark bevel, a gold edge and red stones
    if c is None or c == DARK: return (38, 24, 14) if c else None
    e = math.sqrt(dist(shapes[0][0], x, y))
    if c == GOLD: return (196, 52, 34)
    if e < 1.0: return (232, 184, 92) if (x + y) < 22 else (166, 112, 44)
    if c == RED: return (188, 52, 40)
    v = 150 + 70 * math.sin(x * .55 - y * .35 + 1) + (18 if (x + y) < 20 else -22); v = max(70, min(240, v)); return (int(v), int(v * .98), int(v * .94))
def write_set(out, name, steel):
  os.makedirs(out + '/cursors', exist_ok=True)
  with open(out + '/index.theme', 'w') as f: f.write(f'[Icon Theme]\nName={name}\nComment=Original cursors\nInherits=Adwaita\n')
  for shapes, hx, hy, names in CUR:
    ims = []
    for sz in (24, 36, 48):
        k, px = 24 / sz, bytearray()
        for y in range(sz):
            for x in range(sz):
                r = g = b = a = 0
                for j in (.17, .5, .83):
                    for i in (.17, .5, .83):
                        c = shade(shapes, (x + i) * k, (y + j) * k); c = metal(shapes, (x + i) * k, (y + j) * k, c) if steel else c
                        if c: r += c[0]; g += c[1]; b += c[2]; a += 255
                px += bytes((b // 9, g // 9, r // 9, a // 9))
        ims.append((sz, struct.pack('<9I', 36, 0xfffd0002, sz, 1, sz, sz, int(hx / k), int(hy / k), 50) + bytes(px)))
    blob = struct.pack('<4sIII', b'Xcur', 16, 0x10000, 3); pos = 16 + 36
    for sz, d in ims: blob += struct.pack('<III', 0xfffd0002, sz, pos); pos += len(d)
    names = names.split()
    with open(f'{out}/cursors/{names[0]}', 'wb') as f: f.write(blob + b''.join(d for _, d in ims))
    for n in names[1:]:
        q = f'{out}/cursors/{n}'
        if os.path.lexists(q): os.unlink(q)
        os.symlink(names[0], q)
write_set(base + '/MosslightSoft', 'Mosslight Soft', False); write_set(base + '/MosslightForged', 'Mosslight Forged', True)
# the icon of Mosslight's own windows
d = base + '/hicolor/scalable/apps'; os.makedirs(d, exist_ok=True)
with open(d + '/org.quickshell.svg', 'w') as f: f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="13" r="10" fill="#ffcd69" opacity=".25"/><path d="M9 5.5a3 3 0 0 1 6 0" stroke="#a8724a" stroke-width="1.8" fill="none"/><rect x="6" y="5" width="12" height="3" rx="1.5" fill="#a8724a"/><rect x="7" y="8" width="10" height="10" rx="3.5" fill="#ffd071"/><path d="M12 9.5q3.5 4.5 0 7q-3.5-2.5 0-7z" fill="#fff8dc"/><rect x="6" y="18" width="12" height="3" rx="1.5" fill="#a8724a"/></svg>')
