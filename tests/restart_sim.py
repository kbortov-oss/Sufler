"""The worker crashes mid-meeting: after a restart nothing is lost and nothing repeats.

restart_sim.py FOLDER_WITH_AUDIO NEW_FOLDER   (e.g. the folder left by live_sim.py)
"""
import json
import os
import pathlib
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
CUT_SECONDS = 14.5            # in the middle of a phrase


def main() -> None:
    src, d = map(pathlib.Path, sys.argv[1:3])
    d.mkdir(parents=True, exist_ok=True)
    env = {**os.environ, "SUFLER_HOME": str(src / "home"), "HF_HUB_OFFLINE": "1"}
    data = {k: (src / f"{k}.f32").read_bytes() for k in ("sys", "mic")}
    cut = int(CUT_SECONDS * 16000) * 4
    for k in data:
        (d / f"{k}.f32").write_bytes(data[k][:cut])

    def run():
        return subprocess.Popen([sys.executable, ROOT / "asr/worker.py", d], stderr=subprocess.DEVNULL, env=env)

    p = run()
    while not (d / "asr.pos").exists():
        time.sleep(.1)
    time.sleep(.5)
    p.kill()
    p.wait()
    first = (d / "transcript.jsonl").read_text().count("\n")
    for k in data:
        (d / f"{k}.f32").write_bytes(data[k])
    (d / "stopped").touch()
    run().wait()
    rows = [json.loads(line) for line in open(d / "transcript.jsonl")]
    expected = sum(1 for _ in open(src / "transcript.jsonl"))
    print("before the crash", first, "total", len(rows), "expected", expected)
    for r in rows:
        print(r["t"], r["who"], r["text"])
    assert len({(r["who"], r["t"]) for r in rows}) == len(rows) == expected, "lost or repeated lines"


if __name__ == "__main__":
    main()
