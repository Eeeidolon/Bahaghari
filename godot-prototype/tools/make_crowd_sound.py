"""Makes the villagers' voices and hand claps from scratch: sound/crowd_*.wav.
Every voice is a stack of harmonics shaped like a vowel. No recordings are used.
Run from godot-prototype."""
import wave
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 22050
rnd = np.random.default_rng(12)
VOWELS = {"a": (760, 1250, 2600), "e": (530, 1850, 2500), "i": (310, 2150, 2900), "o": (500, 880, 2500), "u": (340, 760, 2300)}
WIDTH = (110, 150, 260); LOUD = (1.0, .55, .28)


def shape(f, vowel, size):
    out = np.full_like(f, .012)
    for at, wide, loud in zip(VOWELS[vowel], WIDTH, LOUD): out += loud / (1 + ((f - at * size) / wide) ** 2)
    return out


def voice(length, pitch, first, last, rise=.05, fall=.2, rough=.012):
    """One villager holding a sound that glides between two vowels. pitch: hertz at even steps in time."""
    n = int(length * RATE); t = np.arange(n) / RATE; x = t / length
    size = 1.0 if np.mean(pitch) < 190 else 1.16
    wander = np.interp(t, np.arange(0, length + .06, .05), rnd.normal(0, rough, int(length / .05) + 3)[:len(np.arange(0, length + .06, .05))])
    f0 = np.interp(x, np.linspace(0, 1, len(pitch)), pitch) * (1 + wander + .012 * np.sin(TAU * rnd.uniform(4.6, 6.2) * t + rnd.uniform(0, 6)))
    phase = TAU * np.cumsum(f0) / RATE; out = np.zeros(n)
    for k in range(1, int(min(26, 5200 / f0.min())) + 1):
        f = f0 * k
        out += np.sin(phase * k + rnd.uniform(0, 6)) * ((1 - x) * shape(f, first, size) + x * shape(f, last, size)) / k ** .55
    breath = sosfilt(butter(2, [700, 3200], "band", fs=RATE, output="sos"), rnd.normal(0, 1, n))
    out += breath * .25
    return out / (np.sqrt(np.mean(out ** 2)) + 1e-9) * np.minimum(1, t / rise) * np.minimum(1, (length - t) / fall)


TAU = 2 * np.pi


def pitch_of(low=(105, 165), high=(195, 290)): return rnd.uniform(*(low if rnd.random() < .52 else high))


def put(mix, piece, at, loud, around=False):
    i = int(at * RATE)
    if around: np.add.at(mix, (i + np.arange(len(piece))) % len(mix), piece * loud)
    else:
        piece = piece[:max(0, len(mix) - i)]; mix[i:i + len(piece)] += piece * loud


def clap():
    n = int(.07 * RATE); t = np.arange(n) / RATE
    centre = rnd.uniform(950, 2300)
    s = sosfilt(butter(2, [centre * .65, centre * 1.5], "band", fs=RATE, output="sos"), rnd.normal(0, 1, n)) * np.exp(-t * rnd.uniform(75, 130)) * np.minimum(1, t / .001)
    return s / np.abs(s).max()


def claps(mix, people, start, stop, loud):
    """Everybody claps at a pace of their own, fading out at different times."""
    for _ in range(people):
        pace = rnd.uniform(.2, .32); at = start + rnd.uniform(0, .35); end = stop - rnd.uniform(0, (stop - start) * .45); own = clap(); far = rnd.uniform(.35, 1)
        while at < end:
            put(mix, own * rnd.uniform(.7, 1), at, loud * far * min(1, (end - at) / .5 + .2)); at += pace * rnd.uniform(.92, 1.08)


def outdoors(mix, around=False):
    """Voices blur into one another round the ring, and the highest tones are lost on the way."""
    n = int(.42 * RATE); t = np.arange(n) / RATE
    tail = rnd.normal(0, 1, n) * np.exp(-t * 13); tail /= np.sqrt((tail ** 2).sum())
    if around:
        long = np.concatenate([mix, mix, mix]); wet = fftconvolve(long, tail)[:len(long)]; long = long * .55 + wet * .6
        long = sosfilt(butter(1, 3600, "low", fs=RATE, output="sos"), long); long = sosfilt(butter(2, 130, "high", fs=RATE, output="sos"), long)
        return long[len(mix):2 * len(mix)]
    mix = mix * .6 + fftconvolve(mix, tail)[:len(mix)] * .6
    mix = sosfilt(butter(1, 4200, "low", fs=RATE, output="sos"), mix)
    return sosfilt(butter(2, 130, "high", fs=RATE, output="sos"), mix)


def save(name, mix, peak):
    mix = np.tanh(mix / np.percentile(np.abs(mix), 99.7) * .9); mix *= peak / np.abs(mix).max()
    with wave.open(f"sound/crowd_{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((mix * 32767).astype("<i2").tobytes())
    print(f"{name:8} {len(mix) / RATE:5.2f} s  peak {np.abs(mix).max():.2f}  level {np.sqrt(np.mean(mix ** 2)):.3f}")


def murmur():
    mix = np.zeros(int(9 * RATE))
    for _ in range(26): # people talking: runs of short syllables with pauses, wrapping round the loop
        base = pitch_of((100, 150), (180, 240)); at = rnd.uniform(0, 9); end = at + 8.4; far = rnd.uniform(.25, 1)
        while at < end:
            for _ in range(rnd.integers(3, 9)):
                long = rnd.uniform(.09, .2); p = base * rnd.uniform(.9, 1.15)
                put(mix, voice(long, [p, p * rnd.uniform(.9, 1.05)], rnd.choice(list("aeiou")), rnd.choice(list("aeiou")), .025, .05), at % 9, far * rnd.uniform(.5, 1), True)
                at += long + rnd.uniform(.01, .06)
            at += rnd.uniform(.3, 1.4)
    save("murmur", outdoors(mix, True), .5)


def cheer(name, length, voices, clappers, held):
    mix = np.zeros(int(length * RATE))
    for _ in range(voices):
        base = pitch_of() * rnd.uniform(1.25, 1.75); at = abs(rnd.normal(0, .11)); far = rnd.uniform(.3, 1)
        while at < length - .7:
            long = min(rnd.uniform(*held), length - at - .05); sound = rnd.choice(["ea", "eo", "oo", "aa", "ae", "ou"])
            top = rnd.uniform(1.12, 1.4)
            put(mix, voice(long, [base * .82, base * top, base * top * .97, base * .8], sound[0], sound[1], .06, long * .45, .02), at, far * np.clip((length - at) / (length * .55), .15, 1))
            at += long + rnd.uniform(.1, .5) if length > 4 else 99
    mix /= np.sqrt(np.mean(mix ** 2))
    claps(mix, clappers, .1, length - .1, 1.5)
    n = np.arange(len(mix)); mix *= np.minimum(1, (len(mix) - n) / (RATE * min(1.6, length * .4)))
    save(name, outdoors(mix), .85)


def applause(name):
    mix = np.zeros(int(1.7 * RATE)); claps(mix, 20, 0, 1.6, 1)
    for _ in range(5): # a few pleased voices among the hands
        p = pitch_of() * 1.2; put(mix, voice(.45, [p, p * 1.2, p * .85], "e", "a", .05, .25), rnd.uniform(0, .5), .10)
    save(name, outdoors(mix), .7)


def ooh():
    mix = np.zeros(int(1.25 * RATE))
    for _ in range(24):
        p = pitch_of() * rnd.uniform(1.05, 1.3); put(mix, voice(rnd.uniform(.6, .95), [p * .95, p * 1.16, p * .8], rnd.choice(["u", "o"]), "u", .09, .4), abs(rnd.normal(0, .07)), rnd.uniform(.3, 1))
    save("ooh", outdoors(mix), .6)


murmur()
applause("clap_a"); applause("clap_b")
cheer("cheer_a", 2.4, 30, 14, (.7, 1.6)); cheer("cheer_b", 2.4, 30, 14, (.7, 1.6))
cheer("roar", 9.0, 34, 26, (.8, 1.9))
ooh()
