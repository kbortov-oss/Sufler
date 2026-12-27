"""Live simulation: a synthetic spoken dialogue is fed into the session files at speaking speed,
the way the app writes them, and the real worker transcribes it. Needs the model and macOS `say`.

live_sim.py EMPTY_FOLDER [--voice NAME]   (default voice: Samantha, English)
Uses the example cards; never touches the real data folder.
"""
import argparse
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
SR, CHUNK, GAP, ECHO_LEVEL = 16000, 1600, 1.2, 0.08
TALK = [("sys", "Good morning. Why is December so much bigger than October?"), ("mic", "Mostly the holiday gift boxes."),
        ("sys", "And how much did the Old Mill café make this year?"), ("mic", "About two hundred seventy thousand."),
        ("sys", "What about payroll and rent?"), ("sys", "If we cut costs, what goes first?")]


def speak(text: str, voice: str, folder: pathlib.Path, i: int) -> np.ndarray:
    """macOS `say` straight into a float32 16 kHz WAV; the samples follow the 'data' chunk header."""
    wav = folder / f"{i}.wav"
    subprocess.run(["say", "-v", voice, "-o", str(wav), "--file-format=WAVE", "--data-format=LEF32@16000", text], check=True)
    raw = wav.read_bytes()
    start = raw.index(b"data") + 8
    return np.frombuffer(raw[start:start + (len(raw) - start) // 4 * 4], np.float32).copy()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=pathlib.Path)
    parser.add_argument("--voice", default="Samantha")
    args = parser.parse_args()
    d = args.folder
    d.mkdir(parents=True, exist_ok=True)
    home = d / "home"
    home.mkdir(exist_ok=True)
    shutil.copy(ROOT / "examples/cards.example.json", home / "cards.json")
    shutil.copy(ROOT / "examples/prompt.example.txt", home / "prompt.txt")
    tracks = {k: np.random.default_rng(0).normal(0, 2e-4, 60 * SR).astype(np.float32) for k in ("sys", "mic")}
    ends, t = [], 2.0
    for i, (who, text) in enumerate(TALK):
        a = speak(text, args.voice, d, i)
        p = int(t * SR)
        tracks[who][p:p + len(a)] += a
        if who == "sys":
            tracks["mic"][p + CHUNK:p + CHUNK + len(a)] += a * ECHO_LEVEL      # speakers leak into the microphone
        t += len(a) / SR
        ends.append(t)
        t += GAP
    total = int((t + 1) * SR)
    for k in tracks:
        (d / f"{k}.f32").touch()
    env = {**os.environ, "SUFLER_HOME": str(home), "HF_HUB_OFFLINE": "1"}
    w = subprocess.Popen([sys.executable, ROOT / "asr/worker.py", d], stderr=open(d / "asr.log", "w"), env=env)
    t0 = time.time()
    while not (d / "asr.status").exists():
        time.sleep(.1)
        if w.poll() is not None:
            sys.exit((d / "asr.log").read_text()[-1500:])
    print(f"ready in {time.time() - t0:.1f} s")
    start = time.time()
    for p in range(0, total, CHUNK):
        for k in tracks:
            with open(d / f"{k}.f32", "ab") as f:
                f.write(tracks[k][p:min(p + CHUNK, total)].tobytes())
        time.sleep(max(0, start + (p + CHUNK) / SR - time.time()))
    (d / "stopped").touch()
    w.wait(30)
    for r in (json.loads(line) for line in open(d / "transcript.jsonl")):
        end = min((e for e in ends if e > r["t"]), default=0)
        print(f"{r['who']:4} {r['wall'] - start - end:4.1f} s after the phrase (model {r['ms']} ms): {r['text']}")
    if (d / "hints.jsonl").exists():
        for line in open(d / "hints.jsonl"):
            print("  card:", json.loads(line)["title"])


if __name__ == "__main__":
    main()
