#!/usr/bin/python3 -I
"""Synthesises the background sounds of the newer worlds into the folders of those worlds (the older ones are in make-sprites.py).
    make-ambience.py [NAME...]     all of them, or only these"""
import array, math, os, random, sys, wave
root = os.path.dirname(os.path.abspath(__file__)); R = 22050; N = 30 * R; TAU = 2 * math.pi
def noise(rnd, lp, hp=0.0):
    y = z = 0.0; o = [0.0] * N; g = rnd.random
    for i in range(N): y += lp * (g() * 2 - 1 - y); z += hp * (y - z); o[i] = y - z
    return o
def swell(d, per, lo, ph=0.0, sharp=1):
    return [v * (lo + (1 - lo) * (.5 + .5 * math.sin(TAU * i / (per * R) + ph)) ** sharp) for i, v in enumerate(d)]
def pluck(d, at, f, dur, vol, bright=.2, fall=5):
    s, n = int(at * R), int(dur * R); w = TAU * f / R
    for i in range(max(0, min(n, N - s))): e = math.exp(-fall * i / n) * min(1, i / 60); d[s + i] += vol * e * (math.sin(w * i) + bright * math.sin(w * i * 2.76))
def tick(rnd, d, at, vol, tone):
    s = int(at * R); y = 0.0
    for i in range(min(900, N - s)): y += tone * (rnd.random() * 2 - 1 - y); d[s + i] += vol * y * math.exp(-i / 110)
    pluck(d, at, 1500 * tone + 500, .05, vol * .25)
def save(name, d):
    F = int(1.5 * R)                      # fades at both ends, so that it can go round
    for i in range(F): d[i] *= i / F; d[-1 - i] *= i / F
    k = 32767 * .5 / max(1e-9, max(abs(v) for v in d))
    with wave.open(f'{root}/shell/worlds/{name}/ambience.wav', 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes(array.array('h', (int(v * k) for v in d)).tobytes())
def mix(*l): return [sum(q) for q in zip(*l)]
def harbour(r):
    d = mix(swell(noise(r, .10, .01), 7.5, .06, 0, 2), swell(noise(r, .035, .002), 10, .3, 2), swell(noise(r, .3, .1), 7.5, 0, .5, 5))
    for s in (6.0, 14.5, 23.0):           # gulls
        for k in range(r.randint(2, 4)):
            b, n = int((s + k * .42) * R), int(.32 * R); ph = 0.0
            for i in range(n): f = 1250 + 520 * math.sin(math.pi * i / n) - 260 * i / n; ph += TAU * f / R; d[b + i] += .010 * math.sin(math.pi * i / n) * (math.sin(ph) + .4 * math.sin(2 * ph))
    for s in (3.2, 18.7): pluck(d, s, 311, 3.2, .035, .5, 4)     # a bell on a buoy
    return d
def archive(r):
    d = mix(swell(noise(r, .008), 11, .6), [v * .25 for v in swell(noise(r, .4, .15), 9, .2, 1)])
    for _ in range(150):                  # candles
        n = int(r.uniform(120, 500)); s = r.randrange(N - n - 1); v = r.uniform(.01, .045); y = 0.0
        for i in range(n): y += .3 * (r.random() * 2 - 1 - y); d[s + i] += v * y * math.exp(-5 * i / n)
    for s in (4.5, 11.0, 19.5, 26.0):     # somebody turns a page
        n = int(.5 * R); b = int(s * R); y = z = 0.0
        for i in range(n): y += .5 * (r.random() * 2 - 1 - y); z += .12 * (y - z); d[b + i] += .05 * (y - z) * math.sin(math.pi * i / n) ** 2 * (.5 + .5 * math.sin(i / 260))
    return d
def cogspire(r):
    d = mix(swell(noise(r, .012), 8, .6), [.02 * math.sin(TAU * 58 * i / R) * (.6 + .4 * math.sin(TAU * i / (R * 4))) for i in range(N)])
    for k in range(29): tick(r, d, k + .5, .16, .55); tick(r, d, k + 1.0 if k < 28 else k + .99, .13, .38)
    for k in range(56): tick(r, d, .7 + k * .52, .03, .8)
    pluck(d, 15, 196, 5, .05, .5, 4)
    return d
def glowcap(r):
    d = mix(swell(noise(r, .010), 12, .5), swell(noise(r, .03, .006), 8, .2, 2))
    for _ in range(26): pluck(d, r.uniform(.5, 28), r.uniform(600, 1300), .3, r.uniform(.01, .035), 0)
    t = 1.5
    while t < 26: pluck(d, t, r.choice((261.6, 329.6, 392, 493.9, 587.3)), 3.4, r.uniform(.008, .018), .15, 4); t += r.uniform(1.8, 4.2)
    return d
def oasis(r):
    d = mix(swell(noise(r, .05, .006), 13, .15), swell(noise(r, .018), 8, .4, 1), [v * .35 for v in swell(noise(r, .25, .12), 13, 0, .3, 3)])
    for s in range(1, 28, 3):             # crickets
        f = r.uniform(3300, 3900)
        for p in range(r.randint(5, 9)):
            b = int((s + p * .085) * R)
            for i in range(900): d[b + i] += .006 * math.sin(math.pi * i / 900) * math.sin(TAU * f * i / R)
    return d
def bell():                               # what the Hourglass rings with
    n = int(1.6 * R); d = [0.0] * n
    for at, f, v in ((0, 784, .8), (.18, 988, .7), (.36, 1175, .9)):
        s = int(at * R)
        for i in range(n - s): t = i / R; d[s + i] += v * math.exp(-3.2 * t) * min(1, i / 40) * (math.sin(TAU * f * t) + .5 * math.exp(-3 * t) * math.sin(TAU * f * 2.76 * t) + .25 * math.exp(-6 * t) * math.sin(TAU * f * 5.4 * t))
    m = max(abs(v) for v in d)
    with wave.open(root + '/sounds/bell.wav', 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes(array.array('h', (int(v / m * 22000) for v in d)).tobytes())
ALL = {'harbour': harbour, 'archive': archive, 'cogspire': cogspire, 'glowcap': glowcap, 'oasis': oasis}
for n in sys.argv[1:] or [*ALL, 'bell']: bell() if n == 'bell' else save(n, ALL[n](random.Random(n)))
