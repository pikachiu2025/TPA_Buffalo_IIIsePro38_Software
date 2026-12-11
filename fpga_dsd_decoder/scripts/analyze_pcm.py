#!/usr/bin/env python3
"""Quick sanity check / spectrum estimate for pcm_out.csv from the TB."""
from __future__ import annotations

import csv
import math
import sys
from pathlib import Path


def main() -> int:
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "pcm_out.csv")
    if not path.exists():
        print(f"missing {path}", file=sys.stderr)
        return 1

    samples: list[int] = []
    with path.open() as f:
        for row in csv.DictReader(f):
            samples.append(int(row["pcm_l"]))

    n = len(samples)
    if n < 8:
        print("too few samples")
        return 1

    mean = sum(samples) / n
    energy = sum((s - mean) ** 2 for s in samples) / n
    rms = math.sqrt(energy)
    peak = max(abs(s - mean) for s in samples)

    # DFT bin nearest 1 kHz assuming fs = 44100
    fs = 44100.0
    target = 1000.0
    k = int(round(target * n / fs))
    re = im = 0.0
    for i, s in enumerate(samples):
        ang = -2.0 * math.pi * k * i / n
        x = s - mean
        re += x * math.cos(ang)
        im += x * math.sin(ang)
    mag = math.sqrt(re * re + im * im) * 2.0 / n

    print(f"N={n} mean={mean:.1f} rms={rms:.1f} peak={peak:.1f}")
    print(f"bin~{target:.0f}Hz (k={k}) magnitude={mag:.1f}")
    if mag > rms * 0.25:
        print("OK: tone energy concentrated near 1 kHz")
        return 0
    print("WARN: tone peak weak relative to RMS (CIC droop / short capture)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
