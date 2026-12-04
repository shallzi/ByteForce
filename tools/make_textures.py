"""Writes assets/textures/paint_noise.png: the one texture all the shaders share.

256x256 RGBA, every channel tiles seamlessly:
  R  painterly brush noise (domain-warped fBm): colour variation, wobbly toon bands
  G  stretched stroke noise: snow strokes, sheen streaks on ice
  B  cellular edge distance (F2 - F1): ice cracks where it is close to 0
  A  sparse sparkle dots: glints on snow and ice

Pure standard library, deterministic (fixed seed). Our own work, CC0.
Usage: python3 tools/make_textures.py [out.png]
"""
import math
import random
import struct
import sys
import zlib
from pathlib import Path

N = 256
SEED = 1225


def smooth(t):
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


def value_noise(period_x, period_y, seed):
    """Tileable value noise with `period` lattice cells across the texture."""
    rng = random.Random(seed)
    grid = [[rng.random() for _ in range(period_x)] for _ in range(period_y)]

    def sample(x, y):
        fx = (x % N) / N * period_x
        fy = (y % N) / N * period_y
        ix, iy = int(fx), int(fy)
        tx, ty = smooth(fx - ix), smooth(fy - iy)
        x0, y0 = ix % period_x, iy % period_y
        x1, y1 = (x0 + 1) % period_x, (y0 + 1) % period_y
        top = grid[y0][x0] + (grid[y0][x1] - grid[y0][x0]) * tx
        bottom = grid[y1][x0] + (grid[y1][x1] - grid[y1][x0]) * tx
        return top + (bottom - top) * ty

    return sample


def fbm(periods, seed):
    layers = [(value_noise(px, py, seed + i), 0.5 ** i) for i, (px, py) in enumerate(periods)]
    total = sum(w for _, w in layers)
    return lambda x, y: sum(f(x, y) * w for f, w in layers) / total


def normalize(values, low_pct=0.02, high_pct=0.98):
    """Stretch so the 2nd..98th percentile spans 0..1: shader thresholds stay meaningful."""
    ordered = sorted(values)
    lo = ordered[int(len(ordered) * low_pct)]
    hi = ordered[int(len(ordered) * high_pct)]
    return [min(1.0, max(0.0, (v - lo) / (hi - lo))) for v in values]


def brush_channel():
    base = fbm([(4, 4), (8, 8), (16, 16), (32, 32)], SEED)
    warp_x = fbm([(4, 4), (8, 8)], SEED + 10)
    warp_y = fbm([(4, 4), (8, 8)], SEED + 20)
    out = []
    for y in range(N):
        for x in range(N):
            wx = (warp_x(x, y) - 0.5) * 70.0
            wy = (warp_y(x, y) - 0.5) * 70.0
            out.append(base(x + wx, y + wy))
    return normalize(out)


def stroke_channel():
    strokes = fbm([(3, 24), (6, 48), (12, 96)], SEED + 30)
    wave = fbm([(4, 4)], SEED + 40)
    out = []
    for y in range(N):
        for x in range(N):
            out.append(strokes(x, y + (wave(x, y) - 0.5) * 40.0))
    return normalize(out)


def crack_channel(cells=7):
    rng = random.Random(SEED + 50)
    size = N / cells
    points = [[((cx + 0.15 + rng.random() * 0.7) * size, (cy + 0.15 + rng.random() * 0.7) * size)
               for cx in range(cells)] for cy in range(cells)]
    out = []
    for y in range(N):
        cy = int(y / size)
        for x in range(N):
            cx = int(x / size)
            d1 = d2 = 1e9
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    gx, gy = cx + ox, cy + oy
                    px, py = points[gy % cells][gx % cells]
                    # Shift wrapped neighbours so distances are seamless across edges.
                    px += (gx - gx % cells) * size
                    py += (gy - gy % cells) * size
                    d = math.hypot(px - x, py - y)
                    if d < d1:
                        d1, d2 = d, d1
                    elif d < d2:
                        d2 = d
            out.append(min(1.0, (d2 - d1) / (size * 0.5)))
    return out


def sparkle_channel(count=900):
    rng = random.Random(SEED + 60)
    out = [0.0] * (N * N)
    for _ in range(count):
        x, y = rng.randrange(N), rng.randrange(N)
        peak = 0.65 + rng.random() * 0.35
        for ox, oy, k in ((0, 0, 1.0), (1, 0, 0.4), (-1, 0, 0.4), (0, 1, 0.4), (0, -1, 0.4)):
            i = ((y + oy) % N) * N + (x + ox) % N
            out[i] = max(out[i], peak * k)
    return out


def write_png(path, channels):
    rows = []
    for y in range(N):
        row = bytearray([0])  # filter: none
        for x in range(N):
            i = y * N + x
            row.extend(int(round(c[i] * 255)) for c in channels)
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("assets/textures/paint_noise.png")
    write_png(out, [brush_channel(), stroke_channel(), crack_channel(), sparkle_channel()])
    print(f"wrote {out} ({out.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
