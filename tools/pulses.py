"""Generate one byte of bass energy per 1/60 s for each local soundtrack."""
from pathlib import Path
import subprocess

import numpy as np


def pulses(path):
    audio = subprocess.check_output([
        "ffmpeg", "-loglevel", "error", "-i", str(path),
        "-af", "lowpass=f=140", "-ar", "12000", "-ac", "1", "-f", "f32le", "-"
    ])
    samples = np.frombuffer(audio, dtype="<f4")
    blocks = samples[:len(samples) // 200 * 200].reshape(-1, 200)
    if not len(blocks):
        raise ValueError(f"{path} is too short")
    rms = np.sqrt(np.mean(blocks ** 2, axis=1))
    low, high = np.percentile(rms, [35, 99])
    scaled = np.clip((rms - low) / max(high - low, 1e-8), 0, 1)
    (scaled * 255).astype("uint8").tofile(path.with_suffix(".pulse"))


if __name__ == "__main__":
    for name in ("sierra", "fundicion", "cola", "rails"):
        pulses(Path(__file__).resolve().parents[1] / "audio" / (name + ".mp3"))
