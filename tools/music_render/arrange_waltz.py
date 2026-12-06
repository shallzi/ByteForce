import importlib.util
import pathlib
import random
import struct
import sys

project = pathlib.Path(sys.argv[1])
out_dir = pathlib.Path(sys.argv[2])
repeats = int(sys.argv[3]) if len(sys.argv) > 3 else 3
spec = importlib.util.spec_from_file_location("sfx", project / "tools" / "make_placeholder_sfx.py")
sfx = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sfx)
WALTZ = sfx.WALTZ
PPQ = 480
BEAT = PPQ
BAR = 3 * BEAT
LOOP = len(WALTZ) * BAR
TEMPO_US = round(sfx.WALTZ_BEAT * 1_000_000)
DRUMS = 9


def vlq(value):
    out = [value & 0x7F]
    value >>= 7
    while value:
        out.insert(0, (value & 0x7F) | 0x80)
        value >>= 7
    return bytes(out)


class Part:
    def __init__(self, name, channel, program=None, pan=64, reverb=60, chorus=0, volume=100, bank=0):
        self.name = name
        self.channel = channel
        self.setup = []
        if channel != DRUMS:
            self.setup.append(bytes([0xB0 | channel, 0, bank]))
        if program is not None:
            self.setup.append(bytes([0xC0 | channel, program]))
        for cc, value in ((7, volume), (10, pan), (91, reverb), (93, chorus), (11, 127)):
            self.setup.append(bytes([0xB0 | channel, cc, value]))
        self.events = []
        self.rng = random.Random(name)

    def note(self, tick, length, note, velocity, jitter=8, vel_jitter=5):
        shift = self.rng.randint(-jitter, jitter) if jitter else 0
        velocity += self.rng.randint(-vel_jitter, vel_jitter) if vel_jitter else 0
        velocity = max(1, min(127, velocity))
        self.events.append((tick + shift, 3, bytes([0x90 | self.channel, note, velocity])))
        self.events.append((tick + shift + max(length, 10), 2, bytes([0x80 | self.channel, note, 0])))

    def cc(self, tick, number, value):
        self.events.append((tick, 1, bytes([0xB0 | self.channel, number, max(0, min(127, int(value)))])))

    def swell(self, tick, length, low, high, steps=12):
        for k in range(steps + 1):
            x = k / steps
            shape = 1.0 - abs(x * 2.0 - 1.0)
            self.cc(tick + int(length * x), 11, low + (high - low) * shape)

    def chunk(self):
        timeline = [(0, 0, bytes([0xFF, 0x03, len(self.name.encode())]) + self.name.encode())]
        timeline += [(0, 1, payload) for payload in self.setup]
        lead_in = BAR
        for rep in range(repeats):
            base = lead_in + rep * LOOP
            for tick, order, payload in self.events:
                timeline.append((base + tick, order, payload))
        timeline.sort(key=lambda e: (e[0], e[1]))
        data = bytearray()
        now = 0
        for tick, _, payload in timeline:
            tick = max(tick, now)
            data += vlq(tick - now) + payload
            now = tick
        end = lead_in + repeats * LOOP + 4 * BAR
        data += vlq(max(end - now, 0)) + b"\xFF\x2F\x00"
        return b"MTrk" + struct.pack(">I", len(data)) + bytes(data)


def tempo_track():
    data = bytearray()
    data += b"\x00\xFF\x51\x03" + TEMPO_US.to_bytes(3, "big")
    data += b"\x00\xFF\x58\x04\x03\x02\x18\x08"
    data += b"\x00\xFF\x59\x02\x00\x01"
    data += vlq(BAR + repeats * LOOP + 4 * BAR) + b"\xFF\x2F\x00"
    return b"MTrk" + struct.pack(">I", len(data)) + bytes(data)


def write(name, parts):
    header = b"MThd" + struct.pack(">IHHH", 6, 1, len(parts) + 1, PPQ)
    (out_dir / name).write_bytes(header + tempo_track() + b"".join(p.chunk() for p in parts))


def phrase(bar):
    within = bar % 8
    return [0, 4, 8, 6, 10, 14, 18, 12][within] + (6 if bar >= 8 else 0)


celesta = Part("Celesta melody", 0, 8, pan=74, reverb=70, chorus=20, volume=104)
flute = Part("Flute doubling", 1, 73, pan=48, reverb=72, volume=84)
pizz_bass = Part("Pizzicato oom", 2, 45, pan=60, reverb=55, volume=110)
arco_bass = Part("Contrabass", 3, 43, pan=58, reverb=50, volume=80)
pahpah = Part("Pizzicato pah-pah", 4, 45, pan=84, reverb=60, volume=92)
harp = Part("Harp", 5, 46, pan=36, reverb=78, volume=82)
pad = Part("Strings pad", 6, 49, pan=64, reverb=80, chorus=30, volume=70)
triangle = Part("Triangle", DRUMS, pan=88, reverb=80, volume=70)

timpani = Part("Timpani", 7, 47, pan=56, reverb=70, volume=104)
cellos = Part("Cellos pulse", 8, 42, pan=50, reverb=60, volume=86)
kit = Part("Bells and drums", DRUMS, 48, pan=70, reverb=72, volume=96)

violins = Part("Strings melody 8va", 10, 48, pan=52, reverb=78, chorus=25, volume=104)
violins2 = Part("Violins melody", 11, 40, pan=40, reverb=74, volume=78)
horns = Part("Horns pah-pah", 12, 60, pan=86, reverb=74, volume=90)
glock = Part("Glockenspiel", 13, 9, pan=76, reverb=80, volume=72)
trumpet = Part("Trumpet fanfare", 14, 56, pan=60, reverb=74, volume=82)

for bar, (chord, bass_note, line) in enumerate(WALTZ):
    t = bar * BAR
    lift = phrase(bar)
    top = max(chord)
    pizz_bass.note(t, BEAT - 40, bass_note, 96 + lift // 2, jitter=4)
    arco_bass.note(t, int(BEAT * 1.6), bass_note - 12 if bass_note >= 40 else bass_note, 58 + lift // 2, jitter=4)
    for beat in (1, 2):
        accent = 66 if beat == 1 else 58
        for k, n in enumerate(sorted(chord)):
            pahpah.note(t + beat * BEAT + k * 6, BEAT // 2 - 20, n, accent + lift // 3, jitter=6)
    for k, n in enumerate(sorted(chord)):
        harp.note(t + k * 40, BAR - 60, n + 12, 52 + lift // 2, jitter=3, vel_jitter=4)
    if bar % 2 == 1:
        for k, n in enumerate(sorted(chord)):
            harp.note(t + 2 * BEAT + k * 50, BEAT - 40, n + 24, 40 + lift // 2, jitter=3, vel_jitter=4)
    for n in chord:
        pad.note(t, BAR - 12, n, 46 + lift, jitter=0, vel_jitter=3)
    pad.swell(t, BAR, 70, 100, 6)
    if bar % 2 == 0:
        triangle.note(t, BEAT, 81, 34 + lift, jitter=3)
    for beat, length, n in line:
        strong = beat == 0
        celesta.note(t + beat * BEAT, length * BEAT - 30, n, (90 if strong else 78) + lift // 2)
        flute.note(t + beat * BEAT, length * BEAT - 12, n, (56 if bar < 8 else 66) + lift // 2, jitter=10)
        violins.note(t + beat * BEAT, length * BEAT - 6, n + 12, (92 if strong else 84) + lift // 2, jitter=10)
        violins2.note(t + beat * BEAT, length * BEAT - 6, n, (80 if strong else 72) + lift // 2, jitter=12)
        glock.note(t + beat * BEAT, BEAT // 2, n + 12, (70 if strong else 60) + lift // 2, jitter=5)
    flute.swell(t, BAR, 96, 120, 6)
    violins.swell(t, BAR, 92, 122, 8)
    violins2.swell(t, BAR, 90, 118, 8)

    timpani.note(t, BEAT, bass_note, 78 + lift, jitter=4)
    cellos.note(t, BEAT - 60, bass_note + 12, 80 + lift // 2, jitter=5)
    cellos.note(t + BEAT, BEAT // 2 - 40, bass_note + 12, 56, jitter=5)
    kit.note(t, BEAT, 36, 88 + lift // 2, jitter=3)
    for beat in (1, 2):
        kit.note(t + beat * BEAT, BEAT // 3, 54, 46 + lift // 2, jitter=5)
    for eighth in range(6):
        kit.note(t + eighth * BEAT // 2, BEAT // 4, 83, (84 if eighth % 2 == 0 else 58) + lift // 2, jitter=6)
    if bar % 8 == 0:
        kit.note(t, BAR, 57, 74 + lift, jitter=0)
    if bar % 8 == 7:
        roll = bass_note if bass_note >= 40 else bass_note + 12
        for k in range(12):
            timpani.note(t + k * BEAT // 4, BEAT // 4 - 6, roll, 50 + k * 6, jitter=2, vel_jitter=3)

    for beat in (1, 2):
        accent = 76 if beat == 1 else 68
        for n in sorted(chord):
            horns.note(t + beat * BEAT, BEAT // 2 - 10, n, accent + lift // 2, jitter=6)
    if bar % 8 == 7:
        for beat, n in ((0, top + 12), (1, top + 12), (2, top + 17)):
            trumpet.note(t + beat * BEAT, BEAT - 60, n, 84 + beat * 6, jitter=4)
    if bar % 8 == 0:
        trumpet.note(t, int(BEAT * 1.5), top + 12, 92, jitter=0)

out_dir.mkdir(parents=True, exist_ok=True)
write("base.mid", [celesta, flute, pizz_bass, arco_bass, pahpah, harp, pad, triangle])
write("drive.mid", [timpani, cellos, kit])
write("lead.mid", [violins, violins2, horns, glock, trumpet])
print("loop ticks", LOOP, "lead-in", BAR, "repeats", repeats, "tempo", 60_000_000 / TEMPO_US)
