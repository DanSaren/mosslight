#!/usr/bin/python3 -I
"""Builds the pixel style's sound effects into sounds/pixel. No downloads. Only needed after changing them."""
import os, struct, wave
root = os.path.dirname(os.path.abspath(__file__))
def snd(name, notes, rate=22050):
    d = bytearray()
    for f, sec in notes:
        n = int(rate * sec)
        for i in range(n): d += struct.pack('<h', int((6000 if (i * f / rate) % 1 < .25 else -6000) * (1 - i / n) ** 1.5))
    with wave.open(f'{root}/sounds/pixel/{name}.wav', 'wb') as w: w.setparams((1, 2, rate, 0, 'NONE', '')); w.writeframes(bytes(d))
os.makedirs(root + '/sounds', exist_ok=True)
os.makedirs(root + "/sounds/pixel", exist_ok=True)
snd('open', [(392, .05), (587, .09)]); snd('close', [(587, .05), (392, .08)]); snd('glint', [(740, .06), (932, .06), (1245, .16)]); snd('note', [(659, .08), (494, .14)]); snd('done', [(392, .08), (494, .08), (587, .08), (784, .2)]); snd('pip', [(698, .04), (932, .07)])
