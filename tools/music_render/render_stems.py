import pathlib
import subprocess
import sys
import wave

import numpy as np

fluidsynth = sys.argv[1]
soundfont = sys.argv[2]
work = pathlib.Path(sys.argv[3])
final = pathlib.Path(sys.argv[4])
RATE = 44100
BEAT_S = 0.36
LOOP = round(16 * 3 * BEAT_S * RATE)
LEAD_IN = round(3 * BEAT_S * RATE)
START = LEAD_IN + LOOP
STEMS = ["base", "drive", "lead"]
SEAM = 4096
BALANCE = {"base": 1.0, "drive": 0.71, "lead": 1.0}
NAMES = {"base": "ice_waltz", "drive": "ice_waltz_drive", "lead": "ice_waltz_lead"}
SETTINGS = {
    "synth.reverb.room-size": "0.72",
    "synth.reverb.damp": "0.35",
    "synth.reverb.width": "0.9",
    "synth.reverb.level": "0.62",
    "synth.chorus.level": "1.2",
    "synth.chorus.depth": "6",
    "synth.polyphony": "512",
    "synth.sample-rate": str(RATE),
}


def render(stem):
    raw = work / f"{stem}.raw"
    cmd = [fluidsynth, "-ni", "-q", "-g", "0.32", "-r", str(RATE), "-T", "raw", "-O", "s16", "-F", str(raw)]
    for key, value in SETTINGS.items():
        cmd += ["-o", f"{key}={value}"]
    cmd += [soundfont, str(work / f"{stem}.mid")]
    subprocess.run(cmd, check=True)
    data = np.frombuffer(raw.read_bytes(), dtype="<i2").astype(np.float64).reshape(-1, 2) / 32768.0
    peak_raw = np.abs(data).max()
    assert peak_raw < 0.999, (stem, "raw clipped", peak_raw)
    assert data.shape[0] >= START + LOOP, (stem, data.shape)
    loop = data[START:START + LOOP]
    nxt = data[START + LOOP:START + 2 * LOOP]
    diff = np.abs(loop[:4096] - nxt[:4096]).max()
    fade = np.linspace(0.0, 1.0, SEAM)[:, None]
    loop = loop.copy()
    loop[:SEAM] = nxt[:SEAM] * (1.0 - fade) + loop[:SEAM] * fade
    return loop, peak_raw, diff


def write_wav(path, samples):
    pcm = np.clip(np.round(samples * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(2)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(pcm.tobytes())


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


loops = {}
for stem in STEMS:
    loop, peak_raw, diff = render(stem)
    loops[stem] = loop
    print(f"{stem}: raw peak {peak_raw:.3f}, repeat mismatch {diff:.5f}, rms {rms_db(loop):.1f} dB")
for stem in STEMS:
    loops[stem] = loops[stem] * BALANCE[stem]
gain = 0.95 / max(np.abs(x).max() for x in loops.values())
full = sum(loops.values())
preview_gain = 0.95 / np.abs(full * gain).max()
final.mkdir(parents=True, exist_ok=True)
for stem in STEMS:
    write_wav(final / f"{NAMES[stem]}.wav", loops[stem] * gain)
write_wav(work / "ice_waltz_full_mix_preview.wav", np.concatenate([full, full]) * gain * preview_gain)
for stem in STEMS:
    x = loops[stem] * gain
    seam = np.abs(x[0] - x[-1]).max()
    print(f"{stem}: final peak {np.abs(x).max():.3f}, rms {rms_db(x):.1f} dB, seam jump {seam:.4f}")
print(f"full: rms {rms_db(full * gain):.1f} dB, gain {gain:.3f}, loop {LOOP} samples = {LOOP / RATE:.3f} s")
