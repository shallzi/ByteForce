import math
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT_DIR = Path(__file__).resolve().parent.parent.parent / "assets" / "audio" / "sfx"
rng = np.random.default_rng(1226)


def n_of(seconds):
    return int(RATE * seconds)


def times(n):
    return np.arange(n) / RATE


def noise(n):
    return rng.uniform(-1.0, 1.0, n)


def env(n, rate, attack=0.002, delay=0.0):
    t = times(n) - delay
    shape = np.where(t < 0.0, 0.0, np.minimum(1.0, np.maximum(t, 0.0) / max(attack, 1e-5)) * np.exp(-rate * np.maximum(t, 0.0)))
    return shape


def hump(n, peak=0.4, sharp=2.0):
    x = np.linspace(0.0, 1.0, n)
    rise = np.clip(x / peak, 0.0, 1.0) ** sharp
    fall = np.clip((1.0 - x) / (1.0 - peak), 0.0, 1.0) ** sharp
    return np.where(x < peak, rise, fall)


def sweep(f_start, f_end, n, speed=30.0):
    t = times(n)
    freq = f_end + (f_start - f_end) * np.exp(-speed * t)
    return np.sin(2.0 * np.pi * np.cumsum(freq) / RATE)


def glide(freq_curve):
    return np.sin(2.0 * np.pi * np.cumsum(freq_curve) / RATE)


def partials(n, freqs, amps, rates, attack=0.0015):
    out = np.zeros(n)
    t = times(n)
    for f, a, r in zip(freqs, amps, rates):
        out += a * np.sin(2.0 * np.pi * f * t + rng.uniform(0, 2 * np.pi)) * env(n, r, attack)
    return out


def svf(x, cutoff, q=0.7, mode="band"):
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    k = 1.0 / q
    ic1 = ic2 = 0.0
    out = np.empty_like(x)
    for i in range(len(x)):
        g = math.tan(math.pi * min(cutoff[i], RATE * 0.45) / RATE)
        a1 = 1.0 / (1.0 + g * (g + k))
        a2 = g * a1
        a3 = g * a2
        v3 = x[i] - ic2
        v1 = a1 * ic1 + a2 * v3
        v2 = ic2 + a2 * ic1 + a3 * v3
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        if mode == "band":
            out[i] = v1
        elif mode == "low":
            out[i] = v2
        else:
            out[i] = x[i] - k * v1 - v2
    return out


def exp_curve(a, b, n):
    return a * (b / a) ** np.linspace(0.0, 1.0, n)


def grains(n, count, span, low, high, grain=(0.002, 0.006), level=(0.3, 1.0)):
    out = np.zeros(n)
    for _ in range(count):
        g = n_of(rng.uniform(*grain))
        start = int(rng.uniform(0.0, span) * RATE)
        if start + g >= n:
            continue
        burst = svf(noise(g), rng.uniform(low, high), 1.4) * env(g, 900.0, 0.0003)
        out[start:start + g] += burst * rng.uniform(*level)
    return out


def room(x, length=0.25, amount=0.15, tone_hz=3500.0):
    m = n_of(length)
    ir = noise(m) * np.exp(-6.9 * times(m) / length)
    ir = svf(ir, tone_hz, 0.6, "low")
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    size = len(x) + m
    wet = np.fft.irfft(np.fft.rfft(x, size * 2) * np.fft.rfft(ir, size * 2))[:size]
    dry = np.concatenate([x, np.zeros(m)])
    return dry + wet * amount


def drive(x, amount):
    return np.tanh(x * amount) / math.tanh(amount)


def pad(x, n):
    return np.concatenate([x, np.zeros(max(0, n - len(x)))])[:n]


def at(x, seconds, n):
    out = np.zeros(n)
    start = n_of(seconds)
    end = min(n, start + len(x))
    out[start:end] = x[:end - start]
    return out


def fade_tail(x, seconds=0.02):
    m = min(len(x), n_of(seconds))
    x = x.copy()
    x[-m:] *= np.linspace(1.0, 0.0, m)
    return x


def saber_swing():
    n = n_of(0.24)
    air = svf(noise(n), exp_curve(700, 4200, n), 1.6) * hump(n, 0.45, 1.6)
    body = svf(noise(n), exp_curve(300, 1200, n), 0.8) * hump(n, 0.4, 2.0) * 0.5
    shing = partials(n, [3150, 4720, 6080], [0.5, 0.35, 0.2], [26, 34, 40]) * at(np.ones(n), 0.06, n) * 0.18
    return fade_tail(air + body + shing)


def saber_hit():
    n = n_of(0.34)
    click = svf(noise(n), 4500, 0.8, "high") * env(n, 700, 0.0002)
    crack = svf(noise(n), 2300, 0.9) * env(n, 55, 0.0005) * 0.9
    body = drive(sweep(240, 62, n, 38) * env(n, 20, 0.001), 2.5) * 0.95
    ring = partials(n, [1190, 1745, 2655, 3920], [1.0, 0.6, 0.45, 0.25], [16, 22, 30, 38]) * 0.32
    hit = click * 0.8 + crack + body + ring
    return fade_tail(drive(room(hit, 0.18, 0.12), 1.6))


def dash():
    n = n_of(0.32)
    whoosh = svf(noise(n), exp_curve(320, 2800, n), 2.2) * env(n, 7.5, 0.015) * 1.4
    rush = svf(noise(n), 500, 0.7, "low") * env(n, 9, 0.01) * 0.8
    push = sweep(130, 55, n, 40) * env(n, 32, 0.001) * 0.7
    pop = svf(noise(n), 2500, 0.8, "high") * env(n, 400, 0.0003) * 0.4
    return fade_tail(drive(whoosh + rush + push + pop, 1.4))


def jump():
    n = n_of(0.28)
    push = sweep(150, 70, n, 45) * env(n, 30, 0.001) * 0.7
    rise = svf(noise(n), exp_curve(450, 2400, n), 1.6) * hump(n, 0.35, 1.5) * 0.9
    flutter = svf(noise(n), 1500, 0.7, "low") * (0.5 + 0.5 * np.sin(2 * np.pi * 28 * times(n))) * env(n, 12, 0.02) * 0.4
    return fade_tail(push + rise + flutter)


def land():
    n = n_of(0.24)
    thud = drive(sweep(115, 45, n, 30) * env(n, 22, 0.001), 2.0)
    crunch = grains(n, 45, 0.07, 1800, 4500)
    puff = svf(noise(n), 350, 0.7, "low") * env(n, 20, 0.003) * 1.2
    return fade_tail(thud + crunch * 0.5 + puff)


def snowball_throw():
    n = n_of(0.2)
    whoosh = svf(noise(n), exp_curve(900, 2100, n), 1.4) * hump(n, 0.35, 1.8)
    slap = svf(noise(n), 1200, 1.0) * env(n, 120, 0.0005) * 0.5
    return fade_tail(whoosh + slap)


def snowball_hit():
    n = n_of(0.26)
    thump = drive(sweep(95, 48, n, 25) * env(n, 28, 0.001), 1.8) * 0.8
    crunch = grains(n, 70, 0.09, 1500, 5000, level=(0.4, 1.0))
    splat = svf(noise(n), 1100, 0.6, "low") * env(n, 30, 0.001) * 0.9
    return fade_tail(thump + crunch * 0.55 + splat)


def bump():
    n = n_of(0.32)
    thump = drive(sweep(105, 42, n, 22) * env(n, 13, 0.001), 2.4)
    knock = partials(n, [410, 1120, 1890], [1.0, 0.55, 0.3], [38, 55, 75]) * 0.45
    rumble = svf(noise(n), 600, 0.7, "low") * env(n, 24, 0.002) * 0.8
    click = svf(noise(n), 3000, 0.8, "high") * env(n, 500, 0.0002) * 0.3
    return fade_tail(drive(thump + knock + rumble + click, 1.3))


def slam():
    n = n_of(0.9)
    boom = drive(sweep(95, 34, n, 9) * env(n, 4.2, 0.002), 2.2)
    sub = np.sin(2 * np.pi * 42 * times(n)) * env(n, 6, 0.004) * 0.5
    crack = svf(noise(n), 1800, 0.7, "high") * env(n, 32, 0.0005) * 0.7
    debris = svf(noise(n), 900, 0.6, "low") * env(n, 6.5, 0.01) * 0.5
    debris += grains(n, 50, 0.35, 800, 3000, grain=(0.004, 0.012), level=(0.1, 0.5))
    return fade_tail(drive(room(boom + sub + crack + debris, 0.55, 0.22, 2500), 1.5), 0.08)


def launch():
    n = n_of(0.42)
    up = svf(noise(n), exp_curve(380, 3400, n), 2.0) * env(n, 6, 0.02) * 1.3
    hit = drive(sweep(200, 70, n, 35) * env(n, 22, 0.001), 2.0) * 0.8
    click = svf(noise(n), 4000, 0.8, "high") * env(n, 600, 0.0002) * 0.6
    shing = partials(n, [2950, 4410], [0.6, 0.35], [14, 20]) * 0.2
    return fade_tail(up + hit + click + shing)


def player_hurt():
    n = n_of(0.42)
    thud = drive(sweep(150, 55, n, 28) * env(n, 18, 0.001), 2.2) * 0.9
    crack = svf(noise(n), 1700, 1.1) * env(n, 60, 0.0005) * 0.7
    t = times(n)
    voice_f = 360 - 160 * np.clip(t / 0.3, 0, 1)
    phase = 2 * np.pi * np.cumsum(voice_f) / RATE
    buzz = np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.33 * np.sin(3 * phase) + 0.25 * np.sin(4 * phase)
    oof = svf(buzz, 850, 2.0) * env(n, 7, 0.02, 0.02) * 0.9
    return fade_tail(thud + crack + oof)


def wood_knock():
    n = n_of(0.2)
    knock = partials(n, [540, 1380, 2460], [1.0, 0.6, 0.35], [34, 50, 70], 0.0008)
    click = svf(noise(n), 3500, 0.9, "high") * env(n, 600, 0.0002) * 0.5
    body = sweep(180, 90, n, 40) * env(n, 30, 0.001) * 0.5
    return fade_tail(drive(knock + click + body, 1.5))


def shatter():
    n = n_of(0.7)
    pings = np.zeros(n)
    for _ in range(55):
        m = n_of(rng.uniform(0.05, 0.25))
        start = int(rng.uniform(0.0, 0.18) * RATE)
        if start + m >= n:
            continue
        f = rng.uniform(2400, 7200)
        pings[start:start + m] += np.sin(2 * np.pi * f * times(m)) * env(m, rng.uniform(18, 40), 0.0004) * rng.uniform(0.1, 0.35)
    crash = svf(noise(n), 2500, 0.6, "high") * env(n, 9, 0.001) * 0.6
    thump = sweep(160, 70, n, 30) * env(n, 25, 0.001) * 0.5
    return fade_tail(room(pings + crash + thump, 0.4, 0.2, 6000), 0.06)


def train_chug():
    beat = 0.4
    n = n_of(beat * 4)
    track = np.zeros(n)
    for k, accent in enumerate((1.0, 0.82, 0.92, 0.82)):
        m = n_of(0.3)
        hiss = svf(noise(m), exp_curve(2600, 1300, m), 0.9) * env(m, 16, 0.004)
        puff = svf(noise(m), 380, 0.8, "low") * env(m, 22, 0.003) * 1.6
        chuff = drive((hiss + puff) * accent, 1.6)
        start = n_of(k * beat)
        end = min(n, start + m)
        track[start:end] += chuff[:end - start]
    for start in (0.17, 0.25, 0.97, 1.05):
        m = n_of(0.03)
        clack = partials(m, [1650, 2900], [1.0, 0.45], [150, 220], 0.0004) * 0.35
        clack += svf(noise(m), 3000, 1.0) * env(m, 300, 0.0002) * 0.2
        s = n_of(start)
        track[s:s + m] += clack
    return track


def train_whistle():
    toot = 0.3
    gap = 0.11
    n = n_of(toot * 2 + gap + 0.25)
    out = np.zeros(n)
    for k in range(2):
        m = n_of(toot)
        t = times(m)
        bend = 1.0 - 0.06 * np.exp(-t * 30.0) - 0.025 * np.clip((t - toot + 0.06) / 0.06, 0, 1)
        vibrato = 1.0 + 0.006 * np.sin(2 * np.pi * 7.0 * t)
        chord = np.zeros(m)
        for f, a in ((622.0, 1.0), (784.0, 0.85), (933.0, 0.7)):
            phase = 2 * np.pi * np.cumsum(f * bend * vibrato) / RATE
            chord += a * (np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase))
        breath = svf(noise(m), 1800, 1.2) * 0.35
        shape = np.minimum(1.0, t / 0.025) * np.minimum(1.0, (toot - t) / 0.05)
        level = 1.0 if k == 0 else 0.92
        voice = (chord + breath) * shape * level
        start = n_of(k * (toot + gap))
        out[start:start + m] += voice
    return fade_tail(room(out, 0.35, 0.18, 4000)[:n], 0.05)


SOUNDS = {
    "saber_swing": (saber_swing, -10.5),
    "saber_hit": (saber_hit, -8.5),
    "dash": (dash, -9.5),
    "jump": (jump, -9.0),
    "land": (land, -11.0),
    "snowball_throw": (snowball_throw, -12.0),
    "snowball_hit": (snowball_hit, -10.0),
    "bump": (bump, -7.0),
    "slam": (slam, -6.0),
    "launch": (launch, -8.5),
    "player_hurt": (player_hurt, -7.0),
    "wood_knock": (wood_knock, -11.0),
    "shatter": (shatter, -11.0),
    "train_chug": (train_chug, -12.0),
    "train_whistle": (train_whistle, -9.0),
}
PEAK_LIMIT = 0.95


def loudness_db(x):
    window = n_of(0.05)
    step = max(1, window // 2)
    levels = [np.sqrt(np.mean(x[i:i + window] ** 2)) for i in range(0, max(1, len(x) - window), step)]
    return 20.0 * math.log10(max(levels) + 1e-9)


def save(name, signal, target_db):
    signal = np.asarray(signal, dtype=float)
    signal = signal - np.mean(signal)
    gain = 10.0 ** ((target_db - loudness_db(signal)) / 20.0)
    gain = min(gain, PEAK_LIMIT / (np.max(np.abs(signal)) or 1.0))
    pcm = np.clip(np.round(signal * gain * 32767.0), -32768, 32767).astype("<i2")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT_DIR / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(pcm.tobytes())
    print(f"  {name}.wav {len(pcm) / RATE:.2f}s, loudness {loudness_db(pcm / 32768.0):.1f} dB, peak {np.max(np.abs(pcm)) / 32768.0:.2f}")


if __name__ == "__main__":
    only = set(sys.argv[1:])
    for sound_name, (make, peak) in SOUNDS.items():
        if only and sound_name not in only:
            continue
        save(sound_name, make(), peak)
