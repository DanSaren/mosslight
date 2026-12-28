#!/usr/bin/python3 -I
"""Draws the small sprites and synthesises the sounds. Everything is generated here; nothing is downloaded or sampled."""
import array, math, os, random, struct, wave, zlib
root = os.path.dirname(os.path.abspath(__file__)); os.makedirs(root + '/shell/scene/sprites', exist_ok=True); os.makedirs(root + '/sounds', exist_ok=True)
def png(name, w, h, f, ss=3):
    rows = bytearray()
    for y in range(h):
        rows.append(0)
        for x in range(w):
            r = g = b = a = 0
            for j in range(ss):
                for i in range(ss):
                    q = f(((x + (i + .5) / ss) / w) * 2 - 1, ((y + (j + .5) / ss) / h) * 2 - 1)
                    if q: r += q[0] * q[3]; g += q[1] * q[3]; b += q[2] * q[3]; a += q[3]
            rows += bytes((int(r / a), int(g / a), int(b / a), min(255, int(255 * a / ss / ss)))) if a else b'\0\0\0\0'
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    with open(f'{root}/shell/scene/sprites/{name}.png', 'wb') as o: o.write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>2I5B', w, h, 8, 6, 0, 0, 0)) + ch(b'IDAT', zlib.compress(bytes(rows), 9)) + ch(b'IEND', b''))
def soft(c, core=.0, p=2.2, k=1): return lambda x, y: (*c, k * (1 if math.hypot(x, y) < core else max(0, 1 - (math.hypot(x, y) - core) / (1 - core)) ** p))
def fly(x, y): d = math.hypot(x, y); return (255, 255, 225, 1) if d < .13 else (235, 245, 130, .75 * max(0, 1 - d) ** 2.4)
png('fly', 32, 32, fly); png('puff', 64, 64, soft((245, 245, 250), .1, 1.6, .8)); png('snow', 24, 24, soft((255, 255, 255), .35, 1.4)); png('warm', 160, 160, soft((255, 196, 100), 0, 2, .75), 1)
png('cool', 160, 160, soft((110, 255, 225), 0, 2, .7), 1)
png('violet', 160, 160, soft((170, 110, 255), 0, 2, .75), 1)
# what flies up when you click, one per school of magic
def star4(c): return lambda x, y: (*[int(v + (255 - v) * max(0, 1 - 2.2 * math.hypot(x, y))) for v in c], min(1, 1.5 * max(0, 1 - (abs(x) ** .5 + abs(y) ** .5)) + max(0, .5 - math.hypot(x, y)) ** 2 * 3))
for n, c in (('arcane', (176, 120, 255)), ('fire', (255, 140, 50)), ('frost', (140, 215, 255)), ('tide', (90, 190, 255))): png('spark-' + n, 24, 24, star4(c))
def runes(x, y):  # the circle that turns behind the start menu's lantern and the lock screen
    r, t = math.hypot(x, y), math.atan2(y, x); v = 0
    for q, w in ((.94, .012), (.78, .007), (.40, .007)): v = max(v, 1 - abs(r - q) / w)
    for k in range(6):                  # two triangles
        a = k * math.pi / 3 + math.pi / 6; d = abs(x * math.cos(a) + y * math.sin(a) - .39)
        if r < .78: v = max(v, 1 - d / .007)
    if .80 < r < .92:                   # staves between the rings
        s = (t / (2 * math.pi) * 24) % 1; k = int(t / (2 * math.pi) * 24 + 24) * 7 % 5; u = (r - .80) / .12; w = abs(s - .5) * .25
        if .12 < u < .88: v = max(v, 1 - w / .012)
        if .12 < u < .88: v = max(v, 1 - abs((s - .5) - (u - .3 - k * .1) * 1.2) / .07 if 0 < s - .5 < .3 else 0)
    g = max(0, 1 - r) ** 1.5 * .25
    return (235, 225, 255, max(0, min(1, v)) * .95 + g) if v > 0 or g > 0 else None
png('runes', 480, 480, runes, 2)
png('spore', 24, 24, lambda x, y: (225, 255, 245, 1) if math.hypot(x, y) < .16 else (95, 240, 195, .7 * max(0, 1 - math.hypot(x, y)) ** 2.2))
png('seed', 28, 28, lambda x, y: (255, 252, 244, .9) if (y < .05 and abs(math.hypot(x, y - .05) - .78) < .09) or (abs(x) < .06 and -.1 < y < .85) or (y < .05 and math.hypot(x, y - .05) < .78 and abs(math.sin(math.atan2(y - .05, x) * 4)) < .16) else None)
# fire that keeps you company: 24 pictures that go round slowly, each hardly different from the last
def ease(a, b, v): v = max(0, min(1, (v - a) / (b - a))); return v * v * (3 - 2 * v)
def fire(tongues):
    """tongues: (x, height, width, sway) at this moment; they melt together, brightest where it is hottest"""
    def f(x, y):
        up = (1 - y) / 2; heat = 0
        for tx, high, wide, sway in tongues:
            u = up / high
            if u >= 1.25: continue
            w = wide * (.62 + .9 * u) * max(0, 1.04 - u) ** .8 if u < .4 else wide * .98 * max(0, 1.04 - u) ** .8 * 1.0
            d = (x - tx - sway * u * u) / max(w, .001); heat += math.exp(-2.6 * d * d) * ease(1.12, .55, u) * ease(-.02, .10, up)
        if heat < .02: return None
        h = min(1.25, heat); return (255, 116 + 104 * ease(.25, .85, h), 26 + 150 * ease(.62, 1.15, h), ease(.05, .62, h) * .95)
    return f
def candle(k): a = k / 24 * 6.2832; return fire([(0, .84 + .035 * math.sin(a) + .02 * math.sin(3 * a + 1), .82, .16 * math.sin(a + .6) + .06 * math.sin(2 * a))])
def hearth(k):
    a = k / 24 * 6.2832; s = math.sin
    return fire([(-.46, .42 + .05 * s(a + 1), .40, .06 * s(a)), (-.16, .70 + .07 * s(2 * a), .42, .10 * s(a + 2)), (.14, .84 + .06 * s(a + 4), .40, .10 * s(a + 1)), (.42, .50 + .06 * s(2 * a + 2.5), .40, .07 * s(a + 3)),
                 (0, .24, 1.05, 0)])   # and the coals under them
for k in range(24): png(f'candle{k}', 36, 56, candle(k)); png(f'hearth{k}', 80, 60, hearth(k))
png('ember', 24, 24, lambda x, y: (255, 240, 180, 1) if math.hypot(x, y) < .22 else (255, 130, 50, .8 * max(0, 1 - math.hypot(x, y)) ** 2))
png('spark', 24, 24, lambda x, y: (255, 236, 170, 1) if abs(x) ** .55 + abs(y) ** .55 < .95 else None)
png('glint', 64, 64, lambda x, y: (255, 246, 205, 1) if abs(x) ** .5 + abs(y) ** .5 < .86 else (255, 205, 95, .45 * max(0, 1 - math.hypot(x, y)) ** 2))
png('petal', 24, 24, lambda x, y: (255, 185 + 40 * x, 205 + 20 * x, .95) if (x / .85) ** 2 + (y / (.42 + .18 * x)) ** 2 < 1 else None)
png('leaf', 24, 24, lambda x, y: ((250, 214, 120, .95) if abs(y) > .06 else (205, 150, 70, .95)) if abs(y) < .45 * (1 - x * x) ** .8 else None)
png('bubble', 32, 32, lambda x, y: (255, 255, 255, .95) if math.hypot(x + .32, y + .36) < .15 else ((225, 250, 255, .7) if .72 < math.hypot(x, y) < .88 else (200, 240, 250, .16)) if math.hypot(x, y) < .88 else None)
png('cog', 28, 28, lambda x, y: (lambda r, a: (int(250 - 60 * r + 20 * (y < 0)), int(196 - 70 * r), int(104 - 40 * r), 1) if .30 < r < (.94 if math.cos(a * 8) > 0 else .70) else None)(math.hypot(x, y), math.atan2(y, x)))
png('dust', 16, 16, lambda x, y: (255, 232, 180, max(0, 1 - math.hypot(x, y)) ** 1.6))
png('page', 40, 40, lambda x, y: ((120, 90, 70, .8) if abs((y * 5) % 1 - .5) < .16 and abs(x) < .42 and abs(y) < .55 else (246, 233, 202, .96)) if abs(x - .08 * math.sin(y * 3)) < .58 and abs(y) < .78 else None)
png('rain', 6, 40, lambda x, y: (205, 225, 245, .75 * (1 - abs(x)) * (.5 + .5 * y)))
for n, k in ((0, -1), (1, 1)): png(f'bird{n}', 48, 30, lambda x, y: (44, 58, 78, .85) if abs(y - (k * .62 * math.sin(min(1, abs(x)) * 2.6) * -1 + .1)) < .17 * (1.1 - abs(x)) + .03 and abs(x) < .95 else None)
R = 22050; rnd = random.Random(7)
def save(name, d, peak=.6):
    m = max(1e-9, max(abs(v) for v in d)); k = 32767 * peak / m
    with wave.open(f'{root}/sounds/{name}.wav', 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes(array.array('h', (int(v * k) for v in d)).tobytes())
def pluck(d, at, f, dur, vol, bright=.35):
    s, n = int(at * R), int(dur * R); w = 2 * math.pi * f / R
    for i in range(min(n, len(d) - s)): e = math.exp(-5 * i / n) * min(1, i / 90); d[s + i] += vol * e * (math.sin(w * i) + bright * math.exp(-9 * i / n) * math.sin(w * i * 3.01) + .2 * e * math.sin(w * i * 2))
def ui(name, notes, L=.7):
    d = [0.0] * int(L * R)
    for at, f, v in notes: pluck(d, at, f, min(.55, L - at), v)
    save(name, d, .5)
ui('open', [(0, 392, .8), (.07, 587.3, .9)]); ui('close', [(0, 523.3, .8), (.07, 349.2, .8)]); ui('note', [(0, 659.3, .8), (.13, 784, .9)], .9); ui('glint', [(0, 784, .7), (.07, 1046.5, .8), (.14, 1318.5, .9)], 1); ui('done', [(0, 392, .8), (.14, 493.9, .8), (.28, 587.3, .8), (.44, 784, 1)], 1.6); ui('pip', [(0, 698.5, .7), (.06, 932.3, .7)], .5)
N = 36 * R
def noise(lp, hp=0.0):
    y = z = 0.0; o = [0.0] * N; g = rnd.random
    for i in range(N): y += lp * (g() * 2 - 1 - y); z += hp * (y - z); o[i] = y - z
    return o
def lfo(d, per, lo, ph=0): return [v * (lo + (1 - lo) * (.5 + .5 * math.sin(6.2832 * i / (per * R) + ph))) for i, v in enumerate(d)]
def amb(name, layers, extra=None):
    d = [sum(q) for q in zip(*layers)]
    if extra: extra(d)
    F = int(1.6 * R)
    for i in range(F): d[i] *= i / F; d[-1 - i] *= i / F
    save('amb-rain' if name == 'rain' else f'../shell/worlds/{name}/ambience', d, .5)
def chirps(d):
    for _ in range(26):
        s = int(rnd.uniform(1, 34) * R); f = rnd.uniform(3900, 4500)
        for p in range(rnd.randint(3, 6)):
            for i in range(700):
                k = s + p * 1500 + i
                if k < N: d[k] += .016 * math.sin(math.pi * i / 700) * math.sin(6.2832 * f * i / R)
def crackle(d):  # little bursts that swell and die; single-sample jumps sound like a broken speaker
    for _ in range(210):
        n = int(rnd.uniform(160, 900)); s = rnd.randrange(N - n - 1); v = rnd.uniform(.02, .11); y = z = 0.0; q = rnd.uniform(.12, .35)
        for i in range(n): y += q * (rnd.random() * 2 - 1 - y); z += q * (y - z); d[s + i] += v * 2.2 * z * min(1, i / 24) * math.exp(-5 * i / n)
def drops(lo, hi, n, v):
    def f(d):
        for _ in range(n): pluck(d, rnd.uniform(.5, 34), rnd.uniform(lo, hi), .25, v * rnd.uniform(.3, 1), 0)
    return f
amb('forest', [lfo(noise(.05, .003), 11, .35)], chirps); amb('ruins', [lfo(noise(.02), 9, .5), lfo(noise(.05, .01), 6, .2, 2)], drops(500, 1100, 30, .035)); amb('cavern', [lfo(noise(.012), 13, .6)], crackle)
amb('isles', [lfo(noise(.07, .01), 12, .25), lfo(noise(.03, .002), 7, .3, 1)]); amb('village', [lfo(noise(.03, .004), 12, .3), lfo(noise(.12, .06), 18, .05, 2)])
def tones(fs, v, long_=3.0):
    def f(d):
        t = 1.0
        while t < 31: pluck(d, t, rnd.choice(fs), long_, v * rnd.uniform(.5, 1), .12); t += rnd.uniform(1.6, 4.5)
    return f
def hum(d):
    for i in range(N): d[i] += .05 * math.sin(6.2832 * 55 * i / R) * (.7 + .3 * math.sin(6.2832 * i / (R * 4.5))) + .022 * math.sin(6.2832 * 110.4 * i / R)
    drops(700, 1500, 22, .05)(d)
def owls(d):
    for s in (5.2, 13.8, 24.5):
        for at, dur in ((0, .28), (.42, .16), (.64, .55)):
            n = int(dur * R); b = int((s + at) * R)
            for i in range(n): d[b + i] += .05 * math.sin(math.pi * i / n) * math.sin(6.2832 * (352 - 14 * i / n) * i / R)
def gate(d): crackle(d); tones((73.4, 98.0), .16, 3.5)(d)
amb('hold', [lfo(noise(.03, .003), 12, .3), lfo(noise(.012), 9, .5)], gate); amb('circle', [lfo(noise(.05, .006), 12, .3)], tones((392, 523.3, 587.3, 784), .045)); amb('tumble', [lfo(noise(.05, .008), 9, .3)], tones((784, 880, 1046.5, 1174.7), .02, .5)); amb('station', [lfo(noise(.014), 13, .6)], hum); amb('raven', [lfo(noise(.022, .002), 12, .25), lfo(noise(.10, .05), 18, .08, 2)], owls)
amb('rain', [noise(.45, .12), lfo(noise(.04), 12, .5)], drops(900, 2200, 160, .05))
# the music is made by render/music.c
