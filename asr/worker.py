"""Live transcription of a running meeting: worker.py SESSION_FOLDER.

Reads sys.f32 and mic.f32 (16 kHz mono float32) as they grow, writes transcript.jsonl and
cards into hints.jsonl. Everything runs on this Mac; the model is loaded from the local cache.
"""
import json
import os
import pathlib
import sys
import time

import mlx_whisper
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from cards import is_echo, load, match  # noqa: E402
from home import home, load_config, read_prompt, whisper_language  # noqa: E402
from segment import FRAME, SR, Segmenter  # noqa: E402

TRACKS = (("sys", "them"), ("mic", "me"))
POLL, ECHO_WINDOW = 0.25, 15.0
NO_SPEECH_MAX, COMPRESSION_MAX = 0.6, 2.4
TARGET_PEAK, MAX_GAIN = 0.5, 60
# Phrases Whisper is known to hallucinate on silence or noise.
JUNK = ("субтитр", "продолжение следует", "спасибо за просмотр", "dimatorzok", "корректор", "подписывайтесь",
        "thanks for watching", "thank you for watching", "subtitles by", "please subscribe")


def transcribe(audio: np.ndarray, prompt: str, model: str, language: str | None) -> str:
    gain = min(TARGET_PEAK / max(float(np.percentile(np.abs(audio), 99.8)), 1e-6), MAX_GAIN)
    result = mlx_whisper.transcribe(np.pad(audio * gain, (0, SR // 4)), path_or_hf_repo=model, language=language,
                                    initial_prompt=prompt or None, condition_on_previous_text=False, temperature=0.0)
    parts = [s["text"].strip() for s in result["segments"]
             if s["no_speech_prob"] < NO_SPEECH_MAX and s["compression_ratio"] < COMPRESSION_MAX]
    return " ".join(p for p in parts if p and (not prompt or p not in prompt) and not any(j in p.lower() for j in JUNK))


def append(path: pathlib.Path, row: dict) -> None:
    with open(path, "a", encoding="utf-8") as f:
        f.write(json.dumps(row, ensure_ascii=False) + "\n")


def read_new(path: pathlib.Path, pos: int) -> tuple:
    if not path.exists():
        return np.zeros(0, np.float32), pos
    size = path.stat().st_size // 4 * 4
    with open(path, "rb") as f:
        f.seek(pos)
        return np.frombuffer(f.read(size - pos), np.float32), size


def heard(path: pathlib.Path) -> list:
    """Lines from the other side before a restart: used to filter echo."""
    rows = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines()] if path.exists() else []
    return [(r["t"], r["text"]) for r in rows if r["who"] == "them"]


def save_position(saved: pathlib.Path, origin: dict, seg: dict) -> None:
    """Atomic: after a crash the next worker continues from the first unread frame."""
    tmp = saved.with_suffix(".tmp")
    tmp.write_text(json.dumps({k: origin[k] + seg[k].base * FRAME * 4 for k, _ in TRACKS}))
    tmp.replace(saved)


def main() -> None:
    session, parent = pathlib.Path(sys.argv[1]), os.getppid()
    config = load_config()
    model, language, prompt = config["model"], whisper_language(config), read_prompt()
    cards = load(home() / "cards.json")
    out, hints, status = session / "transcript.jsonl", session / "hints.jsonl", session / "asr.status"
    transcribe(np.random.default_rng(0).normal(0, 0.01, SR).astype(np.float32), prompt, model, language)  # warm up
    saved = session / "asr.pos"
    pos = json.loads(saved.read_text()) if saved.exists() else {k: 0 for k, _ in TRACKS}
    shift = {k: v / 4 / SR for k, v in pos.items()}
    origin = dict(pos)
    seg, theirs, shown = {k: Segmenter() for k, _ in TRACKS}, heard(out), {}
    out.touch()
    status.write_text("ready")
    while os.getppid() == parent:
        finished = (session / "stopped").exists()
        for key, who in TRACKS:
            audio, pos[key] = read_new(session / f"{key}.f32", pos[key])
            phrases = seg[key].feed(audio) + (seg[key].flush() if finished else [])
            for start, sound in phrases:
                t0, at = time.time(), start + shift[key]
                text = transcribe(sound, prompt, model, language)
                if not text:
                    continue
                if key == "mic" and is_echo(text, [s for a, s in theirs if abs(at - a) < ECHO_WINDOW]):
                    continue
                if key == "sys":
                    theirs = theirs + [(at, text)]
                append(out, {"t": round(at, 1), "who": who, "text": text, "ms": round((time.time() - t0) * 1000), "wall": time.time()})
                hits, shown = match(cards, text, at, shown)
                for c in hits:
                    append(hints, {"kind": "card", "wall": time.time(), **{k: v for k, v in c.items() if k not in ("re", "keys")}})
            save_position(saved, origin, seg)
        if finished:
            break
        time.sleep(POLL)
    status.write_text("done")


if __name__ == "__main__":
    main()
