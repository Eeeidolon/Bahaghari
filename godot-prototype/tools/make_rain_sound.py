"""Makes the rain and thunder of Tag-ulan from filtered noise: sound/rain.wav, sound/thunder_*.wav.
No recordings are used. Run from godot-prototype."""
import wave
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 22050
rnd = np.random.default_rng(7)


def band(x, lo, hi): return sosfilt(butter(2, [lo, hi], "band", fs=RATE, output="sos"), x)


def save(name, x, loud):
    x = np.tanh(x / np.sqrt(np.mean(x ** 2)) * loud) * .9
    with wave.open(f"sound/{name}.wav", "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes((x * 32767).astype("<i2").tobytes())


def rain(length=6.0, seam=.8):
    """A soft hiss with single drops in it, its end folded over its beginning."""
    n = int((length + seam) * RATE); x = band(rnd.normal(0, 1, n), 1200, 4200) * .22 + band(rnd.normal(0, 1, n), 380, 1300) * .8 + band(rnd.normal(0, 1, n), 130, 420) * .9
    x *= 1 + .12 * np.interp(np.arange(n), np.linspace(0, n, 14), rnd.normal(0, 1, 14))
    for _ in range(int(length * 130)): # drops on leaves, roofs and puddles
        m = int(rnd.uniform(.006, .03) * RATE); at = rnd.integers(0, n - m); t = np.arange(m) / RATE
        x[at:at + m] += np.sin(6.283 * rnd.uniform(500, 2300) * t * (1 + t * rnd.uniform(0, 12))) * np.exp(-t * rnd.uniform(150, 420)) * rnd.uniform(.1, .9)
    m = int(seam * RATE); up = np.sqrt(np.linspace(0, 1, m)); head, tail = x[:m] * up, x[-m:] * up[::-1]
    out = x[:-m].copy(); out[:m] = head + tail
    return out


def thunder(length, near):
    n = int(length * RATE); t = np.arange(n) / RATE; x = np.zeros(n)
    for _ in range(9): # rolls that come and go
        at = rnd.uniform(0, length * .55); x += band(rnd.normal(0, 1, n), 60, rnd.uniform(150, 420)) * np.clip((t - at) / .06, 0, 1) * np.exp(-np.clip(t - at, 0, None) * rnd.uniform(1.6, 4)) * rnd.uniform(.4, 1)
    x += band(rnd.normal(0, 1, n), 300, 1500) * np.exp(-t * 9) * near
    return x * np.minimum(1, t / .02) * np.minimum(1, (length - t) / .8)


save("rain", rain(), .28); save("thunder_a", thunder(3.4, .5), .5); save("thunder_b", thunder(3.0, .1), .45)
