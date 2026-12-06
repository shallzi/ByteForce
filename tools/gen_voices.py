#!/usr/bin/env python3

import argparse
import csv
import json
import math
import os
import re
import struct
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINES_FILE = ROOT / "src" / "cutscene" / "intro_lines.gd"
CSV_FILE = ROOT / "locale" / "translations.csv"
VOICE_DIR = ROOT / "assets" / "audio" / "voice"
RATE = 22050


VOICES = {
    "narrator": "JBFqnCBsd6RMkjVDRZzb",
    "nutcracker": "TxGEqnHWrfWFTfGW9XjX",
    "king": "2EiwWnXFnvU5JabPnv8n",
    "king_left": "D38z5RcWu1voky8WS1ja",
    "king_right": "SOYHLrjzK2X1ezoPC6cr",
    "mouse": "jBpfuIE2acCO8z3wKNLl",
    "heavy": "VR6AewLTigWG4xSOukaG",
}
DEFAULT_MODEL = "eleven_multilingual_v2"
MODEL_BY_LANGUAGE = {"kk": "eleven_v3"}

DELIVERY = {
    "calm": (0.65, 0.15), "warm": (0.6, 0.25), "ominous": (0.5, 0.45), "wonder": (0.55, 0.35),
    "excited": (0.3, 0.7), "menacing": (0.45, 0.6), "sly": (0.45, 0.55), "giggly": (0.3, 0.75),
    "gruff": (0.5, 0.5), "surprised": (0.35, 0.6), "heroic": (0.45, 0.6), "furious": (0.25, 0.85),
    "battle_cry": (0.25, 0.85), "encouraging": (0.55, 0.35), "playful": (0.4, 0.6),
}

WINDOWS = {
    "narrator": {"voice": "Pavel", "pitch": 0.9, "rate": 0.95, "en_shift": 0.84},
    "nutcracker": {"voice": "Pavel", "pitch": 1.22, "rate": 1.05, "en_shift": 0.93},
    "king": {"voice": "Pavel", "pitch": 0.55, "rate": 0.92, "en_shift": 0.74},
    "king_left": {"voice": "Pavel", "pitch": 0.72, "rate": 0.86, "en_shift": 0.8},
    "king_right": {"voice": "Irina", "pitch": 1.35, "rate": 1.12, "en_shift": 1.12},
    "mouse": {"voice": "Irina", "pitch": 1.7, "rate": 1.2, "en_shift": 1.3},
    "heavy": {"voice": "Pavel", "pitch": 0.5, "rate": 0.88, "en_shift": 0.7},
}
ACTING = {
    "calm": (1.0, 0.95), "warm": (1.02, 0.97), "ominous": (0.92, 0.88), "wonder": (1.03, 0.93),
    "excited": (1.1, 1.15), "menacing": (0.95, 0.9), "sly": (0.97, 0.9), "giggly": (1.1, 1.1),
    "gruff": (0.95, 0.92), "surprised": (1.15, 1.12), "heroic": (1.0, 0.97), "furious": (1.05, 1.12),
    "battle_cry": (1.12, 1.2), "encouraging": (1.03, 1.0), "playful": (1.08, 1.05),
}

FX = {
    "narrator": {"echo": 0.07},
    "king": {"chorus": 0.5, "echo": 0.16},
    "king_left": {"echo": 0.1},
    "king_right": {"echo": 0.1},
    "mouse": {"shift": 1.22},
    "heavy": {"drive": 1.8},
}


def read_lines():
    source = LINES_FILE.read_text(encoding="utf-8")
    block = source.split("const LINES", 1)[1].split("}", 1)[0]
    found = re.findall(r'"(\w+)":\s*\[&"(\w+)",\s*&"(\w+)"\]', block)
    if not found:
        sys.exit(f"No lines found in {LINES_FILE}")
    return {line: (speaker, emotion) for line, speaker, emotion in found}


def read_texts():
    with open(CSV_FILE, encoding="utf-8", newline="") as file:
        rows = list(csv.reader(file))
    header = rows[0]
    return {row[0]: dict(zip(header[1:], row[1:])) for row in rows[1:] if row and row[0].startswith("INTRO_")}


def read_wav(path):
    with wave.open(str(path), "rb") as file:
        channels, width, rate = file.getnchannels(), file.getsampwidth(), file.getframerate()
        raw = file.readframes(file.getnframes())
    if width != 2:
        sys.exit(f"{path}: expected 16-bit audio")
    samples = struct.unpack(f"<{len(raw) // 2}h", raw)
    mono = [sum(samples[i:i + channels]) / (channels * 32768.0) for i in range(0, len(samples), channels)]
    return mono, rate


def write_wav(path, signal):
    path.parent.mkdir(parents=True, exist_ok=True)
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x)) * 32767)) for x in signal)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)


def resample(signal, factor):
    count = int(len(signal) / factor)
    out = []
    for i in range(count):
        position = i * factor
        j = int(position)
        k = position - j
        a = signal[j]
        b = signal[j + 1] if j + 1 < len(signal) else a
        out.append(a + (b - a) * k)
    return out


def trim(signal, threshold=0.02, pad=0.08):
    loudest = max((abs(x) for x in signal), default=0.0) or 1.0
    loud = [i for i, x in enumerate(signal) if abs(x) > threshold * loudest]
    if not loud:
        return signal
    start = max(0, loud[0] - int(pad * RATE))
    end = min(len(signal), loud[-1] + int(pad * RATE * 2))
    return signal[start:end]


def fade(signal, seconds=0.02):
    n = min(int(seconds * RATE), len(signal) // 2)
    for i in range(n):
        signal[i] *= i / n
        signal[-1 - i] *= i / n
    return signal


def normalise(signal, peak=0.89):
    loudest = max((abs(x) for x in signal), default=0.0) or 1.0
    return [x * peak / loudest for x in signal]


def echo(signal, amount, delay=0.11, repeats=3):
    out = signal + [0.0] * int(delay * RATE * repeats)
    step = int(delay * RATE)
    for r in range(1, repeats + 1):
        gain = amount * (0.55 ** (r - 1))
        for i, x in enumerate(signal):
            out[i + step * r] += x * gain
    return out


def chorus(signal, amount):
    low = [0.0] * int(0.025 * RATE) + resample(signal, 0.96)
    high = [0.0] * int(0.04 * RATE) + resample(signal, 1.05)
    length = max(len(signal), len(low), len(high))
    out = [0.0] * length
    for part, gain in ((signal, 1.0), (low, amount), (high, amount * 0.7)):
        for i, x in enumerate(part):
            out[i] += x * gain
    return out


def drive(signal, amount):
    return [math.tanh(x * amount) / math.tanh(amount) for x in signal]


def finish(signal, speaker, shift=1.0):
    fx = FX.get(speaker, {})
    if abs(shift - 1.0) > 0.001:
        signal = resample(signal, shift)
    signal = normalise(trim(signal))
    if "drive" in fx:
        signal = drive(signal, fx["drive"])
    if "chorus" in fx:
        signal = chorus(signal, fx["chorus"])
    if "echo" in fx:
        signal = echo(signal, fx["echo"])
    return fade(normalise(signal))


def record_elevenlabs(jobs, model_override, voices):
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        sys.exit("Set ELEVENLABS_API_KEY first (your ElevenLabs API key).")
    for job in jobs:
        stability, style = DELIVERY.get(job["emotion"], (0.5, 0.4))
        model = model_override or MODEL_BY_LANGUAGE.get(job["language"], DEFAULT_MODEL)
        body = json.dumps({
            "text": job["text"],
            "model_id": model,
            "voice_settings": {"stability": stability, "similarity_boost": 0.8, "style": style,
                               "use_speaker_boost": True},
        }).encode("utf-8")
        url = f"https://api.elevenlabs.io/v1/text-to-speech/{voices[job['speaker']]}?output_format=pcm_22050"
        request = urllib.request.Request(url, data=body, method="POST", headers={
            "xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/pcm"})
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                raw = response.read()
        except urllib.error.HTTPError as error:
            sys.exit(f"ElevenLabs refused {job['language']}/{job['line']}: {error.code} {error.read()[:300]!r}")
        samples = struct.unpack(f"<{len(raw) // 2}h", raw[:len(raw) // 2 * 2])
        signal = [s / 32768.0 for s in samples]
        write_wav(job["out"], finish(signal, job["speaker"]))
        print(f"  {job['language']}/{job['line']}.wav")


def record_windows(jobs):
    if os.name != "nt":
        sys.exit("The windows engine needs Windows (its built-in speech synthesis).")
    with tempfile.TemporaryDirectory() as scratch:
        requests, shifts = [], {}
        for index, job in enumerate(jobs):
            cast = WINDOWS[job["speaker"]]
            pitch, speed = ACTING.get(job["emotion"], (1.0, 1.0))
            raw = Path(scratch) / f"{index}.wav"
            if job["language"] == "en":
                shift = cast["en_shift"] * pitch
                requests.append({"text": job["text"], "engine": "sapi", "voice": "Zira",
                                 "pitch": 1.0, "rate": cast["rate"] * speed / shift, "out": str(raw)})
            else:
                shift = 1.0
                requests.append({"text": job["text"], "engine": "winrt", "voice": cast["voice"],
                                 "pitch": min(2.0, cast["pitch"] * pitch), "rate": cast["rate"] * speed,
                                 "out": str(raw)})
            shifts[index] = shift * FX.get(job["speaker"], {}).get("shift", 1.0)
        job_file = Path(scratch) / "jobs.json"
        job_file.write_text(json.dumps(requests, ensure_ascii=False), encoding="utf-8")
        helper = Path(__file__).resolve().parent / "tts_windows.ps1"
        subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(helper),
                        "-Jobs", str(job_file)], check=True)
        for index, job in enumerate(jobs):
            signal, rate = read_wav(Path(scratch) / f"{index}.wav")
            signal = finish(signal, job["speaker"], shifts[index] * rate / RATE)
            write_wav(job["out"], signal)
            print(f"  {job['language']}/{job['line']}.wav")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--engine", choices=["elevenlabs", "windows"], default="elevenlabs")
    parser.add_argument("--lang", help="comma-separated languages (default: ru,en,kk; windows: ru,en)")
    parser.add_argument("--only", help="comma-separated line ids")
    parser.add_argument("--voice", action="append", default=[], metavar="SPEAKER=ID",
                        help="ElevenLabs voice id for a character")
    parser.add_argument("--model", help="ElevenLabs model id for every language")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    lines = read_lines()
    texts = read_texts()
    languages = (args.lang or ("ru,en" if args.engine == "windows" else "ru,en,kk")).split(",")
    if args.engine == "windows" and "kk" in languages:
        print("Note: Windows has no Kazakh voice; the Russian voices will read the Kazakh text.")
    only = set(args.only.split(",")) if args.only else None
    voices = dict(VOICES)
    for entry in args.voice:
        speaker, _, voice_id = entry.partition("=")
        if speaker not in voices or not voice_id:
            sys.exit(f"--voice {entry}: expected one of {sorted(voices)}=<voice id>")
        voices[speaker] = voice_id

    jobs = []
    for language in languages:
        for line, (speaker, emotion) in lines.items():
            if only and line not in only:
                continue
            text = texts.get(f"INTRO_{line.upper()}", {}).get(language, "").strip()
            if not text:
                print(f"  (no {language} text for {line}, skipped)")
                continue
            jobs.append({"line": line, "speaker": speaker, "emotion": emotion, "language": language,
                         "text": text, "out": VOICE_DIR / language / f"{line}.wav"})
    if args.dry_run:
        for job in jobs:
            print(f"{job['language']}/{job['line']} [{job['speaker']}, {job['emotion']}]: {job['text']}")
        return
    print(f"Recording {len(jobs)} lines with {args.engine} into {VOICE_DIR}")
    if args.engine == "elevenlabs":
        record_elevenlabs(jobs, args.model, voices)
    else:
        record_windows(jobs)


if __name__ == "__main__":
    main()

