"""Makes the drums of Tag-ani from scratch: sound/drums.wav, a loop of four bars.
A skin is a few tones that fall as they fade, with a short slap of noise. Run from godot-prototype."""
import wave
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 22050; BEAT = .48; BARS = 4
rnd = np.random.default_rng(9); n = int(RATE * BEAT * 4 * BARS); mix = np.zeros(n)


def hit(at, pitch, loud, long, slap):
    t = np.arange(int(RATE * long * 4)) / RATE
    f = pitch * (1 + .55 * np.exp(-t * 34)) * rnd.uniform(.985, 1.015)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = sum(a * np.sin(phase * k) * np.exp(-t / long * d) for k, a, d in ((1, 1, 1), (1.59, .42, 1.9), (2.14, .24, 2.6), (2.65, .13, 3.4)))
    noise = sosfilt(butter(2, [500, 3400], "band", fs=RATE, output="sos"), rnd.normal(0, 1, t.size))
    x = (x + noise * np.exp(-t * 95) * slap) * np.minimum(1, t / .002) * loud * rnd.uniform(.9, 1.08)
    spot = (int((at * BEAT + rnd.normal(0, .004)) * RATE) + np.arange(t.size)) % n # what rings on comes round again
    np.add.at(mix, spot, x)


for bar in range(BARS):
    b = bar * 4
    for at in (0, 1.5, 2) + ((3.5,) if bar % 2 else ()): hit(b + at, 74, 1.0 if at == 0 else .74, .2, .35) # the big drum
    for at, loud in ((.5, .3), (1, .5), (1.75, .24), (2.5, .34), (3, .55), (3.25, .26)): hit(b + at, 172, loud, .085, .6) # the small one
    for at in (.0, 1.0, 2.0, 3.0): hit(b + at + .5, 620, .09, .03, .8) # a stick on wood
    if bar == BARS - 1:
        for k in range(6): hit(b + 3 + k / 6, 190, .22 + .05 * k, .07, .6)
mix = np.tanh(mix / np.abs(mix).max() * 1.5) * .8
with wave.open("sound/drums.wav", "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes((mix * 32767).astype("<i2").tobytes())
