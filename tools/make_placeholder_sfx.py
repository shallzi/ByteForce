#!/usr/bin/env python3

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
AUDIO_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio"
OUT_DIR = AUDIO_DIR / "sfx"
MUSIC_DIR = AUDIO_DIR / "music"

random.seed(1225)


def frames(duration):
    return int(RATE * duration)


def noise(count):
    return [random.uniform(-1.0, 1.0) for _ in range(count)]


def lowpass(signal, smoothing):
    out, y = [], 0.0
    for i, x in enumerate(signal):
        a = smoothing[i] if isinstance(smoothing, list) else smoothing
        y += a * (x - y)
        out.append(y)
    return out


def tone(frequency_at, count, harmonics=((1, 1.0),)):
    out, phase = [], 0.0
    for i in range(count):
        phase += 2.0 * math.pi * frequency_at(i / RATE) / RATE
        out.append(sum(amp * math.sin(phase * h) for h, amp in harmonics))
    return out


def decay(count, rate, attack=0.004):
    return [min(1.0, (i / RATE) / attack) * math.exp(-rate * i / RATE) for i in range(count)]


def bump(count):
    return [math.sin(math.pi * i / count) ** 2 for i in range(count)]


def mix(*signals):
    length = max(len(s) for s in signals)
    return [sum(s[i] for s in signals if i < len(s)) for i in range(length)]


def scale(signal, envelope):
    return [x * e for x, e in zip(signal, envelope)]


def silence_pad(signal, duration):
    return [0.0] * frames(duration) + signal


def save(name, signal, peak=0.7, folder=OUT_DIR):
    loudest = max(abs(x) for x in signal) or 1.0
    data = b"".join(struct.pack("<h", int(x / loudest * peak * 32767)) for x in signal)
    folder.mkdir(parents=True, exist_ok=True)
    with wave.open(str(folder / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)
    print(f"  {name}.wav")


def saber_swing():
    n = frames(0.2)
    sweep = [0.05 + 0.45 * math.sin(math.pi * i / n) for i in range(n)]
    return scale(lowpass(noise(n), sweep), bump(n))


def saber_hit():
    n = frames(0.2)
    ring = scale(tone(lambda t: 1150, n, ((1, 1.0), (1.5, 0.6), (2.27, 0.4))), decay(n, 22))
    thump = scale(tone(lambda t: 130, n), decay(n, 30))
    click = scale(noise(frames(0.01)), decay(frames(0.01), 200))
    return mix([x * 0.5 for x in ring], thump, click)


def snowball_throw():
    n = frames(0.13)
    return scale(lowpass(noise(n), 0.12), [b * 0.9 for b in bump(n)])


def snowball_hit():
    n = frames(0.15)
    crunch = [x if random.random() > 0.35 else 0.0 for x in lowpass(noise(n), 0.35)]
    thump = scale(tone(lambda t: 90, n), decay(n, 40))
    return mix(scale(crunch, decay(n, 25)), [x * 0.6 for x in thump])


def mouse_squeak():
    n = frames(0.14)
    squeak = tone(lambda t: 2300 + 3500 * t + 180 * math.sin(2 * math.pi * 35 * t), n)
    return scale(squeak, decay(n, 12, attack=0.008))


def bump_sound():
    n = frames(0.22)
    body = tone(lambda t: 95 - 120 * t, n)
    rumble = lowpass(noise(n), 0.08)
    return scale(mix(body, [x * 0.8 for x in rumble]), decay(n, 16))


def dash():
    n = frames(0.18)
    sweep = [0.03 + 0.3 * i / n for i in range(n)]
    return scale(lowpass(noise(n), sweep), bump(n))


def surf_mount():
    n = frames(0.32)
    chirp = tone(lambda t: 320 + 1600 * t, n, ((1, 1.0), (3, 0.3)))
    swish = lowpass(noise(n), 0.2)
    return scale(mix(chirp, [x * 0.5 for x in swish]), decay(n, 7, attack=0.01))


def player_hurt():
    n = frames(0.35)
    groan = tone(lambda t: 440 - 750 * t + 12 * math.sin(2 * math.pi * 18 * t), n, ((1, 1.0), (3, 0.35), (5, 0.2)))
    return scale(groan, decay(n, 6))


def bell(frequency, duration):
    n = frames(duration)
    return scale(tone(lambda t: frequency, n, ((1, 1.0), (2, 0.3), (3.01, 0.12))), decay(n, 7))


def rank_up():
    return mix(bell(1047, 0.45), silence_pad(bell(1319, 0.37), 0.08), silence_pad(bell(1568, 0.29), 0.16))


def perfect_dodge():
    n = frames(0.3)
    shimmer = scale(tone(lambda t: 1500 + 5000 * t, n), decay(n, 9))
    return mix(shimmer, silence_pad(bell(2093, 0.22), 0.08))


def gate():
    n = frames(0.6)
    rumble = scale(lowpass(noise(n), 0.04), bump(n))
    cracks = [0.0] * n
    for start in (0.05, 0.22, 0.4):
        crack = scale(lowpass(noise(frames(0.05)), 0.6), decay(frames(0.05), 70))
        offset = frames(start)
        for i, x in enumerate(crack):
            cracks[offset + i] += x * 0.5
    return mix([x * 3.0 for x in rumble], cracks)


def zone_clear():
    notes = [(784, 0.0), (1047, 0.07), (1319, 0.14), (1568, 0.21)]
    return mix(*(silence_pad(bell(f, 0.6 - start), start) for f, start in notes))


def victory():
    melody = [(523, 0.0, 0.3), (659, 0.15, 0.3), (784, 0.3, 0.3)]
    chord = [(523, 0.5), (659, 0.5), (784, 0.5), (1047, 0.5)]
    parts = [silence_pad(bell(f, length), start) for f, start, length in melody]
    parts += [silence_pad(bell(f, 1.4), start) for f, start in chord]
    return mix(*parts)


def defeat():
    notes = [(659, 0.0), (523, 0.3), (440, 0.6)]
    parts = [silence_pad(bell(f, 0.9), start) for f, start in notes]
    n = frames(1.6)
    low = scale(tone(lambda t: 110, n, ((1, 1.0), (2, 0.4))), decay(n, 2.5, attack=0.05))
    return mix(*parts, silence_pad([x * 0.6 for x in low], 0.6))


def step_done():
    return mix(bell(1319, 0.3), silence_pad(bell(1760, 0.35), 0.06))


def ui_click():
    n = frames(0.05)
    return scale(tone(lambda t: 1800 - 6000 * t, n), decay(n, 60, attack=0.001))


def beat_note(frequency):
    return mix(bell(frequency, 0.5), [x * 0.35 for x in bell(frequency * 2, 0.25)])


def beat_1():
    return beat_note(880)


def beat_2():
    return beat_note(1047)


def beat_3():
    return beat_note(1319)


def grand_waltz():
    notes = [(880, 0.0), (1047, 0.05), (1319, 0.1), (1760, 0.15), (2093, 0.2), (2637, 0.25)]
    parts = [silence_pad(bell(f, 1.0 - start), start) for f, start in notes]
    n = frames(1.0)
    shimmer = scale(tone(lambda t: 3200 + 900 * math.sin(t * 50), n), decay(n, 4))
    swell = scale(tone(lambda t: 220, n, ((1, 1.0), (2, 0.5))), bump(n))
    return mix(*parts, [x * 0.25 for x in shimmer], [x * 0.5 for x in swell])


def freeze():
    n = frames(0.5)
    crackle = [x * (1.0 if random.random() < 0.08 else 0.15) for x in noise(n)]
    crackle = scale(crackle, decay(n, 6))
    return mix([x * 0.7 for x in crackle], silence_pad(bell(2637, 0.4), 0.08), silence_pad(bell(3136, 0.3), 0.14))


def shatter():
    n = frames(0.12)
    crack = scale(noise(n), decay(n, 30, attack=0.001))
    shards = [silence_pad(bell(random.uniform(2500, 4200), 0.25), random.uniform(0.02, 0.2)) for _ in range(7)]
    return mix(crack, *[[x * 0.35 for x in s] for s in shards])


def pickup():
    n = frames(0.08)
    pop = scale(tone(lambda t: 300 + 2500 * t, n), decay(n, 25, attack=0.002))
    return mix(pop, silence_pad(bell(1568, 0.3), 0.04), silence_pad(bell(2093, 0.3), 0.1))


def gift_break():
    n = frames(0.25)
    paper = scale(lowpass(noise(n), 0.5), decay(n, 14))
    thump = scale(tone(lambda t: 140 - 200 * t, frames(0.15)), decay(frames(0.15), 20))
    return mix(paper, thump, silence_pad(bell(1319, 0.3), 0.06))


def train_whistle():
    n = frames(0.7)
    vibrato = lambda base: (lambda t: base * (1.0 + 0.01 * math.sin(t * 38)))
    whistle = mix(tone(vibrato(587), n, ((1, 1.0), (2, 0.2))), tone(vibrato(740), n, ((1, 0.8), (2, 0.15))))
    steam = lowpass(noise(n), 0.3)
    return scale(mix(whistle, [x * 0.4 for x in steam]), bump(n))


def _rank_stinger(rank):
    root = 523.25 * 2 ** ((rank - 1) * 2 / 12)
    steps = [1.0, 1.26, 1.5, 2.0][: 2 + min(rank, 2)]
    parts = [silence_pad(bell(root * k, 0.5 - 0.05 * i), 0.055 * i) for i, k in enumerate(steps)]
    if rank >= 4:
        chord = mix(*[bell(root * 2 * k, 0.9) for k in (1.0, 1.26, 1.5)])
        parts.append(silence_pad([x * 0.6 for x in chord], 0.22))
        sparkle = [silence_pad(bell(random.uniform(3000, 5200), 0.3), random.uniform(0.2, 0.6)) for _ in range(4 + rank)]
        parts += [[x * 0.25 for x in sp] for sp in sparkle]
    if rank >= 6:
        n = frames(1.4)
        shimmer = tone(lambda t: root * 4 * (1 + 0.004 * math.sin(2 * math.pi * 6 * t)), n, ((1, 1.0), (1.5, 0.4), (2, 0.3)))
        parts.append(silence_pad(scale(shimmer, [min(1.0, i / frames(0.3)) * math.exp(-2.2 * i / RATE) for i in range(n)]), 0.25))
    return mix(*parts)


def rank_down():
    n = frames(0.55)
    fall = scale(tone(lambda t: 660 * (1 - 0.7 * t / 0.55), n, ((1, 1.0), (2, 0.4), (3, 0.2))), decay(n, 5))
    crack = scale(noise(frames(0.1)), decay(frames(0.1), 35, attack=0.001))
    shards = [silence_pad(bell(random.uniform(2400, 4800), 0.3), random.uniform(0.0, 0.25)) for _ in range(9)]
    return mix([x * 0.7 for x in fall], crack, *[[x * 0.3 for x in sh] for sh in shards])


def hit_chime():
    return mix(bell(1760, 0.6), silence_pad(bell(2217, 0.55), 0.02), silence_pad(bell(2637, 0.5), 0.04))


def taunt():
    def knock(pitch):
        n = frames(0.07)
        body = scale(tone(lambda t: pitch, n, ((1, 1.0), (2.7, 0.5))), decay(n, 55, attack=0.001))
        click = scale(noise(n), decay(n, 90, attack=0.0005))
        return mix(body, [x * 0.5 for x in click])
    return mix(knock(820), silence_pad(knock(980), 0.13), silence_pad(knock(1180), 0.24))


def jump():
    n = frames(0.22)
    whoosh = lowpass(noise(n), 0.25)
    return mix(scale(whoosh, bump(n)), scale(tone(lambda t: 300 + 900 * t, n), decay(n, 14)))


def launch():
    n = frames(0.35)
    whoosh = scale(lowpass(noise(n), 0.35), bump(n))
    ring = scale(tone(lambda t: 500 + 1400 * t / 0.35, n, ((1, 1.0), (2.01, 0.3))), decay(n, 8))
    return mix(whoosh, [x * 0.6 for x in ring])


def slam():
    n = frames(0.7)
    boom = scale(tone(lambda t: 120 * math.exp(-4 * t) + 38, n, ((1, 1.0), (2, 0.3))), decay(n, 4.5, attack=0.002))
    burst = scale(lowpass(noise(frames(0.35)), 0.4), decay(frames(0.35), 10, attack=0.001))
    return mix(boom, [x * 0.7 for x in burst])


def lock_on():
    return mix(bell(1320, 0.12), silence_pad(bell(1760, 0.14), 0.05))


def land():
    n = frames(0.12)
    return scale(lowpass(noise(n), 0.2), decay(n, 25, attack=0.002))


def dodge_flash():
    n = frames(0.5)
    whoosh = scale(lowpass(noise(n), [0.1 + 0.6 * i / n for i in range(n)]), decay(n, 7))
    sweep = scale(tone(lambda t: 2400 + 3000 * t, n), decay(n, 10))
    return mix(whoosh, [x * 0.5 for x in sweep], silence_pad(bell(3136, 0.4), 0.04), silence_pad(bell(4186, 0.35), 0.1))


def slowmo():
    n = frames(0.6)
    fall = scale(tone(lambda t: 600 * math.exp(-2.5 * t) + 90, n, ((1, 1.0), (1.5, 0.4))), bump(n))
    return mix(fall, [x * 0.25 for x in scale(lowpass(noise(n), 0.08), bump(n))])


def empty_click():
    n = frames(0.08)
    return scale(tone(lambda t: 900, n, ((1, 1.0), (3, 0.3))), decay(n, 60, attack=0.001))


def scoop():
    n = frames(0.3)
    crunch = [x * (1.0 if random.random() < 0.25 else 0.3) for x in lowpass(noise(n), 0.35)]
    return scale(crunch, bump(n))


def nut_crack():
    n = frames(0.18)
    snap = scale(noise(n), decay(n, 35, attack=0.0005))
    knock = scale(tone(lambda t: 420, n, ((1, 1.0), (2.3, 0.4))), decay(n, 30))
    return mix(snap, [x * 0.6 for x in knock])


def fuse():
    n = frames(0.5)
    hiss = [x * (1.0 if random.random() < 0.1 else 0.4) for x in lowpass(noise(n), 0.8)]
    return scale(hiss, [0.6 + 0.4 * math.sin(i / RATE * 60) for i in range(n)])


def explosion():
    n = frames(1.0)
    boom = scale(tone(lambda t: 90 * math.exp(-3 * t) + 32, n, ((1, 1.0), (2, 0.5), (3, 0.2))), decay(n, 3.5, attack=0.002))
    rumble = scale(lowpass(noise(n), 0.12), decay(n, 4, attack=0.001))
    crack = scale(noise(frames(0.1)), decay(frames(0.1), 30, attack=0.0005))
    return mix(boom, [x * 0.9 for x in rumble], [x * 0.6 for x in crack])


def wall_break():
    parts = [explosion()]
    for _ in range(9):
        m = frames(0.12)
        brick = scale(tone(lambda t, f=random.uniform(150, 400): f, m, ((1, 1.0), (2.7, 0.3))), decay(m, 25))
        parts.append(silence_pad([x * 0.4 for x in brick], random.uniform(0.15, 0.9)))
    return mix(*parts)


def shoot():
    n = frames(0.2)
    twang = scale(tone(lambda t: 260 + 120 * math.exp(-20 * t), n, ((1, 1.0), (2, 0.5), (3, 0.25))), decay(n, 18))
    snap = scale(noise(frames(0.03)), decay(frames(0.03), 80, attack=0.0005))
    return mix(twang, [x * 0.5 for x in snap])


def orb_shot():
    n = frames(0.16)
    return scale(tone(lambda t: 900 - 2500 * t, n, ((1, 1.0), (2, 0.2))), decay(n, 18))


def roar():
    n = frames(1.2)
    growl = scale(tone(lambda t: 85 + 30 * math.sin(t * 34) + 40 * t, n, ((1, 1.0), (2, 0.7), (3, 0.5), (4, 0.3), (6, 0.2))), bump(n))
    breath = scale(lowpass(noise(n), 0.25), bump(n))
    squeal = scale(tone(lambda t: 1400 + 500 * math.sin(t * 9), n), [b * 0.5 for b in bump(n)])
    return mix(growl, [x * 0.5 for x in breath], [x * 0.15 for x in squeal])


def stairs():
    parts = []
    for i in range(6):
        m = frames(0.07)
        parts.append(silence_pad(scale(lowpass(noise(m), 0.3), decay(m, 40)), i * 0.09))
    n = frames(0.7)
    parts.append(silence_pad([x * 0.6 for x in scale(lowpass(noise(n), 0.15), bump(n))], 0.3))
    return mix(*parts)


def danger():
    return mix(bell(660, 0.12), silence_pad(bell(660, 0.12), 0.1))


def pendulum():
    n = frames(0.5)
    return scale(lowpass(noise(n), 0.12), bump(n))

def seamless(signal, fade):
    f = frames(fade)
    body = signal[:-f]
    for i in range(f):
        k = i / f
        body[i] = body[i] * k + signal[len(signal) - f + i] * (1.0 - k)
    return body


def scatter(track, signal, start, volume):
    for i, x in enumerate(signal):
        if start + i < len(track):
            track[start + i] += x * volume


def clock_chime():
    n = frames(3.2)
    partials = ((0.5, 0.6), (1, 1.0), (1.19, 0.45), (1.5, 0.35), (2.0, 0.3), (2.52, 0.18), (3.01, 0.1))
    body = scale(tone(lambda t: 196, n, partials), decay(n, 1.3, attack=0.003))
    strike = scale(lowpass(noise(frames(0.03)), 0.5), decay(frames(0.03), 120))
    return mix(body, [x * 0.6 for x in strike])


def mice_horde():
    n = frames(2.6)
    track = [0.0] * n
    for _ in range(260):
        tap = scale(lowpass(noise(frames(0.02)), 0.5), decay(frames(0.02), 150))
        scatter(track, tap, random.randint(0, n - 1), random.uniform(0.2, 0.5))
    for _ in range(18):
        m = frames(random.uniform(0.08, 0.18))
        base, rise = random.uniform(1900, 3200), random.uniform(-2000, 5000)
        squeak = tone(lambda t, b=base, r=rise: b + r * t + 150 * math.sin(2 * math.pi * 30 * t), m)
        scatter(track, scale(squeak, decay(m, 10, attack=0.01)), random.randint(0, n - 1), random.uniform(0.15, 0.35))
    swell = [min(1.0, i / (n * 0.3)) * min(1.0, (n - i) / (n * 0.25)) for i in range(n)]
    return scale(track, swell)


def boom():
    n = frames(1.6)
    thud = scale(tone(lambda t: 70 - 30 * t, n, ((1, 1.0), (2, 0.3))), decay(n, 3.0, attack=0.002))
    rumble = scale(lowpass(noise(n), 0.03), decay(n, 2.2, attack=0.01))
    crack = scale(lowpass(noise(frames(0.06)), 0.7), decay(frames(0.06), 50))
    return mix(thud, [x * 3.0 for x in rumble], [x * 0.7 for x in crack])


def magic_sparkle():
    notes = [1319, 1760, 2217, 2637, 3520]
    parts = [silence_pad([x * 0.5 for x in bell(f, 0.8)], i * 0.08) for i, f in enumerate(notes)]
    n = frames(1.3)
    shimmer = scale(tone(lambda t: 5200 + 1400 * math.sin(t * 60), n), [b * 0.5 for b in bump(n)])
    return mix(*parts, [x * 0.15 for x in shimmer])


def wood_knock():
    n = frames(0.18)
    body = scale(tone(lambda t: 520, n, ((1, 1.0), (2.3, 0.5), (3.9, 0.25))), decay(n, 38, attack=0.001))
    tap = scale(lowpass(noise(frames(0.01)), 0.6), decay(frames(0.01), 300))
    return mix(body, tap)


def saber_draw():
    n = frames(0.45)
    sweep = [0.1 + 0.5 * i / n for i in range(n)]
    scrape = scale(lowpass(noise(n), sweep), [math.sin(math.pi * i / n) ** 0.5 for i in range(n)])
    m = frames(0.8)
    ring = scale(tone(lambda t: 2400, m, ((1, 1.0), (1.51, 0.5), (2.76, 0.3))), decay(m, 5))
    return mix([x * 0.6 for x in scrape], silence_pad([x * 0.35 for x in ring], 0.36))


def whoosh():
    n = frames(0.9)
    sweep = [0.02 + 0.25 * math.sin(math.pi * i / n) ** 2 for i in range(n)]
    return scale(lowpass(noise(n), sweep), bump(n))


def ui_hover():
    n = frames(0.09)
    return scale(tone(lambda t: 2637, n, ((1, 1.0), (2, 0.2))), decay(n, 45, attack=0.002))


def ui_confirm():
    return mix(bell(1319, 0.5), silence_pad(bell(1976, 0.6), 0.07), silence_pad([x * 0.4 for x in bell(2637, 0.5)], 0.14))


def wind_loop():
    n = frames(10.0)
    gust = [0.04 + 0.05 * (0.5 + 0.5 * math.sin(4 * math.pi * i / n + 1.3 * math.sin(6 * math.pi * i / n))) for i in range(n)]
    air = lowpass(lowpass(noise(n), gust), 0.3)
    level = [0.55 + 0.45 * (0.5 + 0.5 * math.sin(4 * math.pi * i / n + 0.8)) for i in range(n)]
    return seamless(scale(air, level), 1.5)


def fire_loop():
    n = frames(6.0)
    roar = [x * 2.5 for x in lowpass(lowpass(noise(n), 0.05), 0.2)]
    crackle = [0.0] * n
    for _ in range(70):
        pop = scale(noise(frames(0.015)), decay(frames(0.015), 260, attack=0.0005))
        scatter(crackle, pop, random.randint(0, n - 1), random.uniform(0.1, 0.6))
    return seamless(mix(roar, lowpass(crackle, 0.7)), 0.8)


def train_chug():
    n = frames(1.6)
    track = [0.0] * n
    for k, accent in enumerate((1.0, 0.45, 0.7, 0.45)):
        m = frames(0.32)
        chuff = scale(lowpass(lowpass(noise(m), 0.35), 0.5), decay(m, 13, attack=0.012))
        scatter(track, chuff, frames(k * 0.4), accent)
    for start in (0.18, 0.27, 0.98, 1.07):
        m = frames(0.025)
        click = scale(tone(lambda t: 1850, m, ((1, 1.0), (2.6, 0.4))), decay(m, 160, attack=0.0008))
        scatter(track, click, frames(start), 0.22)
    whirr = scale(tone(lambda t: 240 + 8 * math.sin(2 * math.pi * 5 * t), n, ((1, 1.0), (2, 0.3))), [0.025] * n)
    return mix(track, whirr)


WALTZ_BEAT = 0.36

WALTZ = [
    ([57, 60, 64], 45, [(0, 2, 76), (2, 1, 72)]),
    ([57, 62, 65], 50, [(0, 1, 74), (1, 1, 77), (2, 1, 76)]),
    ([55, 59, 62], 43, [(0, 2, 74), (2, 1, 71)]),
    ([55, 60, 64], 48, [(0, 3, 72)]),
    ([57, 60, 65], 41, [(0, 1, 69), (1, 1, 72), (2, 1, 77)]),
    ([57, 62, 65], 50, [(0, 2, 76), (2, 1, 74)]),
    ([56, 59, 64], 40, [(0, 1, 71), (1, 1, 74), (2, 1, 80)]),
    ([56, 62, 64], 40, [(0, 3, 76)]),
    ([57, 60, 64], 45, [(0, 1, 81), (1, 1, 79), (2, 1, 76)]),
    ([57, 62, 65], 50, [(0, 2, 77), (2, 1, 74)]),
    ([55, 59, 62], 43, [(0, 1, 79), (1, 1, 77), (2, 1, 74)]),
    ([55, 60, 64], 48, [(0, 2, 76), (2, 1, 72)]),
    ([57, 60, 65], 41, [(0, 1, 77), (1, 1, 76), (2, 1, 74)]),
    ([56, 59, 64], 40, [(0, 2, 71), (2, 1, 68)]),
    ([57, 60, 64], 45, [(0, 3, 69)]),
    ([56, 59, 64], 40, [(0, 1, 64), (1, 1, 68), (2, 1, 71)]),
]


def midi_hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def ice_waltz():
    total = frames(len(WALTZ) * 3 * WALTZ_BEAT)
    track = [0.0] * total

    def add(signal, at_time, volume):
        start = frames(at_time)
        for i, x in enumerate(signal):
            track[(start + i) % total] += x * volume

    def voice(note, length, harmonics, decay_rate, attack=0.004):
        n = frames(length)
        return scale(tone(lambda t: midi_hz(note), n, harmonics), decay(n, decay_rate, attack))

    for bar, (chord, bass, melody) in enumerate(WALTZ):
        bar_time = bar * 3 * WALTZ_BEAT
        add(voice(bass, 1.0, ((1, 1.0), (2, 0.35)), 3.5, attack=0.01), bar_time, 0.55)
        for beat in (1, 2):
            for note in chord:
                add(voice(note, 0.4, ((1, 1.0), (2, 0.5), (3, 0.2)), 9), bar_time + beat * WALTZ_BEAT, 0.16)
        for beat in range(3):
            tick = noise(frames(0.08))
            tick = [x - y for x, y in zip(tick, lowpass(tick, 0.3))]
            add(scale(tick, decay(frames(0.08), 45)), bar_time + beat * WALTZ_BEAT, 0.12 if beat else 0.2)
        for beat, length, note in melody:
            add(voice(note, length * WALTZ_BEAT + 0.8, ((1, 1.0), (2, 0.35), (3, 0.12), (4.2, 0.06)), 3.0),
                bar_time + beat * WALTZ_BEAT, 0.45)
    return track


def _render_bars(add_bar):
    total = frames(len(WALTZ) * 3 * WALTZ_BEAT)
    track = [0.0] * total

    def add(signal, at_time, volume):
        start = frames(at_time)
        for i, x in enumerate(signal):
            track[(start + i) % total] += x * volume

    for bar, (chord, bass, melody) in enumerate(WALTZ):
        add_bar(add, bar, bar * 3 * WALTZ_BEAT, chord, bass, melody)
    return track


def ice_waltz_drive():
    def kick():
        n = frames(0.3)
        return scale(tone(lambda t: 95 * math.exp(-9 * t) + 42, n), decay(n, 9, attack=0.002))

    def brush(length=0.12):
        n = frames(length)
        hiss = noise(n)
        hiss = [x - y for x, y in zip(hiss, lowpass(hiss, 0.15))]
        return scale(lowpass(hiss, 0.6), decay(n, 22, attack=0.003))

    def jingle():
        n = frames(0.09)
        hiss = noise(n)
        hiss = [x - y for x, y in zip(hiss, lowpass(hiss, 0.5))]
        shake = [math.sin(2 * math.pi * 38 * i / RATE) ** 2 for i in range(n)]
        return scale(scale(hiss, shake), decay(n, 30))

    def timpani(note):
        n = frames(0.5)
        return scale(tone(lambda t: midi_hz(note) * (1 + 0.02 * math.exp(-20 * t)), n, ((1, 1.0), (1.5, 0.4), (2, 0.25))), decay(n, 6, attack=0.003))

    def bar(add, index, t, chord, bass, melody):
        add(kick(), t, 0.9)
        add(brush(), t + WALTZ_BEAT, 0.45)
        add(brush(), t + 2 * WALTZ_BEAT, 0.4)
        for e in range(6):
            add(jingle(), t + e * WALTZ_BEAT / 2, 0.32 if e % 2 == 0 else 0.2)
        if index % 8 == 7:
            for k in range(6):
                add(timpani(bass - 12 if bass > 40 else bass), t + k * WALTZ_BEAT / 2, 0.25 + 0.08 * k)
    return _render_bars(bar)


def ice_waltz_lead():
    def lead(note, length):
        n = frames(length)
        f = midi_hz(note + 12)
        saw = tuple((k, 1.0 / k) for k in range(1, 9))
        sig = tone(lambda t: f * (1 + 0.006 * math.sin(2 * math.pi * 5.5 * t) * min(1.0, t / 0.25)), n, saw)
        env = [min(1.0, i / frames(0.03)) * math.exp(-1.2 * i / RATE) for i in range(n)]
        return lowpass(scale(sig, env), 0.45)

    def stab(notes):
        n = frames(0.2)
        brass = tuple((k, 0.8 / k) for k in range(1, 7))
        sig = mix(*[tone(lambda t, f=midi_hz(x + 12): f, n, brass) for x in notes])
        return lowpass(scale(sig, decay(n, 12, attack=0.012)), 0.5)

    def bar(add, index, t, chord, bass, melody):
        for beat, length, note in melody:
            add(lead(note, length * WALTZ_BEAT + 0.15), t + beat * WALTZ_BEAT, 0.42)
        for beat in (1, 2):
            add(stab(chord), t + beat * WALTZ_BEAT, 0.16)
    return _render_bars(bar)


RENDERED_MUSIC = {"ice_waltz", "ice_waltz_drive", "ice_waltz_lead"}
RENDERED_SFX = {"saber_swing", "saber_hit", "dash", "jump", "land", "snowball_throw", "snowball_hit", "bump", "slam",
                "launch", "player_hurt", "wood_knock", "shatter", "train_chug", "train_whistle"}

MUSIC = {
    "ice_waltz": (ice_waltz, 0.8),
    "ice_waltz_drive": (ice_waltz_drive, 0.5),
    "ice_waltz_lead": (ice_waltz_lead, 0.5),
}


class Loop:

    def __init__(self, bars, beats_per_bar, beat):
        self.beat = beat
        self.bar = beats_per_bar * beat
        self.total = frames(bars * self.bar)
        self.data = [0.0] * self.total

    def add(self, signal, at_time, volume):
        start = frames(at_time)
        for i, x in enumerate(signal):
            self.data[(start + i) % self.total] += x * volume

    def note(self, midi, at_time, length, harmonics, decay_rate, volume, attack=0.004):
        n = frames(length)
        self.add(scale(tone(lambda t: midi_hz(midi), n, harmonics), decay(n, decay_rate, attack)), at_time, volume)

    def pad(self, notes, at_time, length, volume, harmonics=((1, 1.0), (2, 0.25))):
        n = frames(length)
        attack, release = frames(min(0.4, length * 0.3)), frames(min(0.6, length * 0.4))
        envelope = [min(1.0, i / attack) * min(1.0, (n - i) / release) for i in range(n)]
        for midi in notes:
            wobble = lambda t, f=midi_hz(midi): f * (1.0 + 0.003 * math.sin(t * 5.0 + f))
            self.add(scale(tone(wobble, n, harmonics), envelope), at_time, volume)


LULLABY = [
    ([60, 64, 67], 48, [(0, 2, 76), (2, 1, 74)]),
    ([57, 60, 64], 45, [(0, 2, 72), (2, 1, 69)]),
    ([57, 60, 65], 41, [(0, 1, 69), (1, 1, 72), (2, 1, 77)]),
    ([55, 59, 62], 43, [(0, 3, 74)]),
    ([60, 64, 67], 48, [(0, 2, 79), (2, 1, 76)]),
    ([55, 59, 64], 40, [(0, 2, 76), (2, 1, 71)]),
    ([57, 60, 65], 41, [(0, 1, 72), (1, 1, 74), (2, 1, 76)]),
    ([55, 59, 62], 43, [(0, 3, 74)]),
    ([57, 60, 64], 45, [(0, 2, 81), (2, 1, 79)]),
    ([57, 60, 65], 41, [(0, 2, 77), (2, 1, 76)]),
    ([60, 64, 67], 48, [(0, 1, 76), (1, 1, 74), (2, 1, 72)]),
    ([55, 59, 62], 43, [(0, 3, 71)]),
    ([57, 60, 65], 41, [(0, 2, 69), (2, 1, 72)]),
    ([55, 59, 62], 43, [(0, 2, 74), (2, 1, 71)]),
    ([60, 64, 67], 48, [(0, 3, 72)]),
    ([55, 59, 65], 43, [(0, 1, 67), (1, 1, 71), (2, 1, 74)]),
]


def intro_calm():
    loop = Loop(len(LULLABY), 3, 0.52)
    music_box = ((1, 1.0), (2, 0.18), (4.07, 0.12), (6.1, 0.05))
    for bar, (chord, bass, melody) in enumerate(LULLABY):
        t = bar * loop.bar
        loop.pad(chord, t, loop.bar + 0.35, 0.09)
        loop.note(bass, t, 2.2, ((1, 1.0), (2, 0.3)), 1.8, 0.32, attack=0.02)
        for beat, beats, midi in melody:
            loop.note(midi + 12, t + beat * loop.beat, beats * loop.beat + 1.4, music_box, 2.4, 0.3)
        loop.note(chord[2] + 24, t + 2 * loop.beat, 0.8, music_box, 6.0, 0.06)
    return loop.data


SNEAK = [
    ([45, 52, 45, 52], [(0, 0.5, 76), (0.5, 0.5, 77), (1, 0.5, 76), (1.5, 0.5, 75), (2, 1, 76)]),
    ([45, 52, 45, 52], [(0, 0.5, 72), (0.5, 0.5, 71), (1, 0.5, 72), (1.5, 0.5, 74), (2, 1.5, 76)]),
    ([50, 57, 50, 57], [(0, 0.5, 77), (0.5, 0.5, 76), (1, 0.5, 74), (1.5, 0.5, 72), (2, 1, 74)]),
    ([52, 59, 52, 56], [(0, 0.5, 71), (0.5, 0.5, 68), (1, 0.5, 71), (1.5, 0.5, 74), (2, 1, 76), (3, 0.5, 75)]),
    ([45, 52, 45, 52], [(0, 0.5, 76), (0.5, 0.5, 77), (1, 0.5, 76), (1.5, 0.5, 75), (2, 1, 76)]),
    ([45, 52, 45, 52], [(0, 0.5, 81), (0.5, 0.5, 80), (1, 0.5, 81), (1.5, 0.5, 83), (2, 1.5, 84)]),
    ([50, 57, 52, 56], [(0, 0.5, 83), (0.5, 0.5, 81), (1, 0.5, 80), (1.5, 0.5, 77), (2, 0.5, 76), (2.5, 0.5, 74)]),
    ([52, 52, 40, 40], [(0, 1, 71), (1, 1, 68), (2, 2, 69)]),
]


def intro_mice():
    bars = SNEAK * 2
    loop = Loop(len(bars), 4, 0.3)
    clarinet = ((1, 1.0), (3, 0.45), (5, 0.2), (7, 0.08))
    for bar, (bass_line, melody) in enumerate(bars):
        t = bar * loop.bar
        second = bar >= len(SNEAK)
        for beat, midi in enumerate(bass_line):
            loop.note(midi - 12, t + beat * loop.beat, 0.35, ((1, 1.0), (2, 0.5), (3, 0.2)), 14, 0.5, attack=0.003)
        for beat, beats, midi in melody:
            loop.note(midi + (12 if second and bar % 2 else 0), t + beat * loop.beat, beats * loop.beat * 0.8,
                      clarinet, 9, 0.22, attack=0.01)
        for beat in range(4):
            pitch = 1250 if beat % 2 else 950
            n = frames(0.06)
            block = scale(tone(lambda t_, p=pitch: p, n, ((1, 1.0), (2.4, 0.3))), decay(n, 70, attack=0.001))
            loop.add(block, t + (beat + 0.5) * loop.beat, 0.12)
        if second:
            loop.pad([45, 52], t, loop.bar, 0.05, ((1, 1.0), (3, 0.2)))
    return loop.data


FANFARE = [
    ([60, 64, 67], 48, [(0, 1, 67), (1, 0.5, 72), (1.5, 0.5, 72), (2, 2, 76)]),
    ([60, 64, 67], 48, [(0, 1, 79), (1, 1, 76), (2, 2, 72)]),
    ([60, 65, 69], 41, [(0, 1, 77), (1, 1, 81), (2, 1, 79), (3, 1, 77)]),
    ([59, 62, 67], 43, [(0, 3, 79), (3, 1, 74)]),
    ([57, 60, 64], 45, [(0, 1, 76), (1, 0.5, 81), (1.5, 0.5, 81), (2, 2, 84)]),
    ([57, 60, 65], 41, [(0, 1, 81), (1, 1, 77), (2, 2, 72)]),
    ([59, 62, 67], 43, [(0, 1, 74), (1, 1, 79), (2, 1, 77), (3, 1, 74)]),
    ([60, 64, 67], 48, [(0, 4, 72)]),
]
FANFARE_TURNAROUND = ([59, 62, 67], 43, [(0, 2, 79), (2, 1, 74), (3, 1, 71)])


def intro_hero():
    bars = FANFARE + FANFARE[:-1] + [FANFARE_TURNAROUND]
    loop = Loop(len(bars), 4, 0.42)
    brass = ((1, 1.0), (2, 0.7), (3, 0.5), (4, 0.3), (5, 0.18))
    for bar, (chord, bass, melody) in enumerate(bars):
        t = bar * loop.bar
        loop.pad(chord, t, loop.bar + 0.2, 0.07, ((1, 1.0), (2, 0.4), (3, 0.15)))
        loop.note(bass - 12, t, loop.bar * 0.5, ((1, 1.0), (2, 0.4)), 2.5, 0.35, attack=0.02)
        loop.note(bass - 5, t + 2 * loop.beat, loop.bar * 0.5, ((1, 1.0), (2, 0.4)), 2.5, 0.28, attack=0.02)
        for beat, beats, midi in melody:
            loop.note(midi, t + beat * loop.beat, beats * loop.beat + 0.25, brass, 1.6, 0.2, attack=0.035)
        for beat in (0, 2):
            n = frames(0.8)
            drum = scale(tone(lambda t_, f=midi_hz(bass - 12): f * (1.0 + 0.15 * math.exp(-t_ * 30)), n,
                              ((1, 1.0), (1.5, 0.4), (2, 0.2))), decay(n, 5, attack=0.002))
            hit = scale(lowpass(noise(frames(0.05)), 0.3), decay(frames(0.05), 60))
            loop.add(mix(drum, hit), t + beat * loop.beat, 0.4)
        if bar % 4 == 3:
            for k in range(8):
                n = frames(0.12)
                roll = scale(lowpass(noise(n), 0.12), decay(n, 25))
                loop.add(roll, t + 3 * loop.beat + k * loop.beat / 8, 0.25 + 0.05 * k)
        loop.note(chord[2] + 24, t, 1.0, ((1, 1.0), (2, 0.3), (3.01, 0.12)), 5, 0.07)
    return loop.data


MUSIC.update({
    "intro_calm": (intro_calm, 0.8),
    "intro_mice": (intro_mice, 0.8),
    "intro_hero": (intro_hero, 0.8),
})


SOUNDS = {
    "saber_swing": saber_swing,
    "saber_hit": saber_hit,
    "snowball_throw": snowball_throw,
    "snowball_hit": snowball_hit,
    "mouse_squeak": mouse_squeak,
    "bump": bump_sound,
    "dash": dash,
    "surf_mount": surf_mount,
    "player_hurt": player_hurt,
    "rank_up": rank_up,
    "perfect_dodge": perfect_dodge,
    "gate": gate,
    "zone_clear": zone_clear,
    "victory": victory,
    "defeat": defeat,
    "ui_click": ui_click,
    "step_done": step_done,
    "beat_1": beat_1,
    "beat_2": beat_2,
    "beat_3": beat_3,
    "grand_waltz": grand_waltz,
    "freeze": freeze,
    "shatter": shatter,
    "pickup": pickup,
    "gift_break": gift_break,
    "train_whistle": train_whistle,
    "rank_down": rank_down,
    "hit_chime": hit_chime,
    "taunt": taunt,
    "jump": jump,
    "launch": launch,
    "slam": slam,
    "lock_on": lock_on,
    "land": land,
    "dodge_flash": dodge_flash,
    "slowmo": slowmo,
    "empty_click": empty_click,
    "scoop": scoop,
    "nut_crack": nut_crack,
    "fuse": fuse,
    "explosion": explosion,
    "wall_break": wall_break,
    "shoot": shoot,
    "orb_shot": orb_shot,
    "roar": roar,
    "stairs": stairs,
    "danger": danger,
    "pendulum": pendulum,
    **{f"rank_up_{r}": (lambda r=r: _rank_stinger(r)) for r in range(1, 7)},
    "clock_chime": clock_chime,
    "mice_horde": mice_horde,
    "boom": boom,
    "magic_sparkle": magic_sparkle,
    "wood_knock": wood_knock,
    "saber_draw": saber_draw,
    "whoosh": whoosh,
    "ui_hover": ui_hover,
    "ui_confirm": ui_confirm,
    "wind_loop": wind_loop,
    "fire_loop": fire_loop,
    "train_chug": train_chug,
}


if __name__ == "__main__":
    import sys
    only = set(sys.argv[1:])
    print(f"Writing placeholder SFX to {OUT_DIR}")
    for sound_name, make in SOUNDS.items():
        if only and sound_name not in only:
            continue
        if not only and sound_name in RENDERED_SFX:
            print(f"Skipping {sound_name}: made by tools/sfx_render")
            continue
        save(sound_name, make())
    print(f"Writing music to {MUSIC_DIR}")
    for track_name, (make, peak) in MUSIC.items():
        if only and track_name not in only:
            continue
        if not only and track_name in RENDERED_MUSIC:
            print(f"Skipping {track_name}: rendered by tools/music_render")
            continue
        save(track_name, make(), peak=peak, folder=MUSIC_DIR)

