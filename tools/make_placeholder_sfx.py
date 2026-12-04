#!/usr/bin/env python3
"""Generates the placeholder sound effects and the background waltz.

Everything is synthesized from scratch (sine waves + filtered noise), and the
waltz melody is our own, so the files are our own work and can be shipped as
CC0. Replace them with final sounds later: the game only cares about the
file names.

Usage:
    python3 tools/make_placeholder_sfx.py              # everything
    python3 tools/make_placeholder_sfx.py beat_1 freeze  # just these sounds
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
AUDIO_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio"
OUT_DIR = AUDIO_DIR / "sfx"
MUSIC_DIR = AUDIO_DIR / "music"

random.seed(1225)  # Same sounds on every run.


# --- Building blocks ---------------------------------------------------------

def frames(duration):
    return int(RATE * duration)


def noise(count):
    return [random.uniform(-1.0, 1.0) for _ in range(count)]


def lowpass(signal, smoothing):
    """One-pole low-pass filter. smoothing in 0..1: lower = darker sound.
    A list of values gives a filter sweep."""
    out, y = [], 0.0
    for i, x in enumerate(signal):
        a = smoothing[i] if isinstance(smoothing, list) else smoothing
        y += a * (x - y)
        out.append(y)
    return out


def tone(frequency_at, count, harmonics=((1, 1.0),)):
    """Oscillator whose frequency can change over time (frequency_at(t) in Hz)."""
    out, phase = [], 0.0
    for i in range(count):
        phase += 2.0 * math.pi * frequency_at(i / RATE) / RATE
        out.append(sum(amp * math.sin(phase * h) for h, amp in harmonics))
    return out


def decay(count, rate, attack=0.004):
    """Exponential decay envelope with a tiny attack to avoid clicks."""
    return [min(1.0, (i / RATE) / attack) * math.exp(-rate * i / RATE) for i in range(count)]


def bump(count):
    """Smooth rise and fall (sin²), for whooshes."""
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


# --- Sounds ------------------------------------------------------------------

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
    # Random gating makes the noise "crunchy", like packed snow.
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
    # C6 – E6 – G6 arpeggio.
    return mix(bell(1047, 0.45), silence_pad(bell(1319, 0.37), 0.08), silence_pad(bell(1568, 0.29), 0.16))


def perfect_dodge():
    n = frames(0.3)
    shimmer = scale(tone(lambda t: 1500 + 5000 * t, n), decay(n, 9))
    return mix(shimmer, silence_pad(bell(2093, 0.22), 0.08))


def gate():
    # Ice wall grinding up or down: low rumble plus a few cracks.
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
    # G5 – C6 – E6 – G6, quick and bright.
    notes = [(784, 0.0), (1047, 0.07), (1319, 0.14), (1568, 0.21)]
    return mix(*(silence_pad(bell(f, 0.6 - start), start) for f, start in notes))


def victory():
    # A little fanfare: C – E – G, then a long C major chord.
    melody = [(523, 0.0, 0.3), (659, 0.15, 0.3), (784, 0.3, 0.3)]
    chord = [(523, 0.5), (659, 0.5), (784, 0.5), (1047, 0.5)]
    parts = [silence_pad(bell(f, length), start) for f, start, length in melody]
    parts += [silence_pad(bell(f, 1.4), start) for f, start in chord]
    return mix(*parts)


def defeat():
    # Slow descending minor line: E – C – A, with a soft low A underneath.
    notes = [(659, 0.0), (523, 0.3), (440, 0.6)]
    parts = [silence_pad(bell(f, 0.9), start) for f, start in notes]
    n = frames(1.6)
    low = scale(tone(lambda t: 110, n, ((1, 1.0), (2, 0.4))), decay(n, 2.5, attack=0.05))
    return mix(*parts, silence_pad([x * 0.6 for x in low], 0.6))


def step_done():
    # E6 – A6, short and light: one tutorial step done.
    return mix(bell(1319, 0.3), silence_pad(bell(1760, 0.35), 0.06))


def ui_click():
    n = frames(0.05)
    return scale(tone(lambda t: 1800 - 6000 * t, n), decay(n, 60, attack=0.001))


def beat_note(frequency):
    """A celesta note in the waltz's key: actions on the beat play along."""
    return mix(bell(frequency, 0.5), [x * 0.35 for x in bell(frequency * 2, 0.25)])


def beat_1():
    return beat_note(880)    # A5: "one"


def beat_2():
    return beat_note(1047)   # C6: "two"


def beat_3():
    return beat_note(1319)   # E6: "three"


def grand_waltz():
    # A minor arpeggio rushing up, over a bright shimmer and a low swell.
    notes = [(880, 0.0), (1047, 0.05), (1319, 0.1), (1760, 0.15), (2093, 0.2), (2637, 0.25)]
    parts = [silence_pad(bell(f, 1.0 - start), start) for f, start in notes]
    n = frames(1.0)
    shimmer = scale(tone(lambda t: 3200 + 900 * math.sin(t * 50), n), decay(n, 4))
    swell = scale(tone(lambda t: 220, n, ((1, 1.0), (2, 0.5))), bump(n))
    return mix(*parts, [x * 0.25 for x in shimmer], [x * 0.5 for x in swell])


def freeze():
    # Ice crackling shut, then a glassy ring.
    n = frames(0.5)
    crackle = [x * (1.0 if random.random() < 0.08 else 0.15) for x in noise(n)]
    crackle = scale(crackle, decay(n, 6))
    return mix([x * 0.7 for x in crackle], silence_pad(bell(2637, 0.4), 0.08), silence_pad(bell(3136, 0.3), 0.14))


def shatter():
    # Ice breaking: a noisy crack and tinkling shards.
    n = frames(0.12)
    crack = scale(noise(n), decay(n, 30, attack=0.001))
    shards = [silence_pad(bell(random.uniform(2500, 4200), 0.25), random.uniform(0.02, 0.2)) for _ in range(7)]
    return mix(crack, *[[x * 0.35 for x in s] for s in shards])


def pickup():
    # A juicy pop and a sparkle: mandarin or baursak picked up.
    n = frames(0.08)
    pop = scale(tone(lambda t: 300 + 2500 * t, n), decay(n, 25, attack=0.002))
    return mix(pop, silence_pad(bell(1568, 0.3), 0.04), silence_pad(bell(2093, 0.3), 0.1))


def gift_break():
    # Wrapping paper and a cardboard thump, then a little bell.
    n = frames(0.25)
    paper = scale(lowpass(noise(n), 0.5), decay(n, 14))
    thump = scale(tone(lambda t: 140 - 200 * t, frames(0.15)), decay(frames(0.15), 20))
    return mix(paper, thump, silence_pad(bell(1319, 0.3), 0.06))


def train_whistle():
    # Two-tone toy steam whistle with a little vibrato.
    n = frames(0.7)
    vibrato = lambda base: (lambda t: base * (1.0 + 0.01 * math.sin(t * 38)))
    whistle = mix(tone(vibrato(587), n, ((1, 1.0), (2, 0.2))), tone(vibrato(740), n, ((1, 0.8), (2, 0.15))))
    steam = lowpass(noise(n), 0.3)
    return scale(mix(whistle, [x * 0.4 for x in steam]), bump(n))


# --- Music -------------------------------------------------------------------

WALTZ_BEAT = 0.36  # Seconds per beat, about 167 BPM.

# Bars of 3 beats in A minor: (chord tones, bass note, melody).
# Melody notes are (beat in bar, length in beats, MIDI note).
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
    """16-bar waltz loop: celesta-like melody, plucked chords on beats 2–3,
    a bass note on beat 1 and soft sleigh-bell ticks. Notes that ring past
    the end wrap around to the start, so the loop is seamless."""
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
            tick = [x - y for x, y in zip(tick, lowpass(tick, 0.3))]  # High-pass: a bright "tss".
            add(scale(tick, decay(frames(0.08), 45)), bar_time + beat * WALTZ_BEAT, 0.12 if beat else 0.2)
        for beat, length, note in melody:
            add(voice(note, length * WALTZ_BEAT + 0.8, ((1, 1.0), (2, 0.35), (3, 0.12), (4.2, 0.06)), 3.0),
                bar_time + beat * WALTZ_BEAT, 0.45)
    return track


MUSIC = {
    "ice_waltz": ice_waltz,
}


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
}


if __name__ == "__main__":
    import sys
    only = set(sys.argv[1:])  # Optional: names of the sounds to (re)make.
    print(f"Writing placeholder SFX to {OUT_DIR}")
    for sound_name, make in SOUNDS.items():
        if only and sound_name not in only:
            continue
        save(sound_name, make())
    if only:
        raise SystemExit
    print(f"Writing music to {MUSIC_DIR}")
    for track_name, make in MUSIC.items():
        save(track_name, make(), peak=0.8, folder=MUSIC_DIR)
