"""Shows a hint in the Sufler window.

hint.py "text" ["title"] [--figure VALUE --label CAPTION [--unit UNIT]]

With --figure the hint gets a big figure plate, like a card.
Writes one line to sessions/current/hints.jsonl; the window picks it up within a second.
"""
import argparse
import json
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "asr"))
from home import current_session  # noqa: E402

MAX_TEXT = 600
MAX_SHORT = 120


def row(args: argparse.Namespace) -> dict:
    out = {"kind": "hint", "title": (args.title or "")[:MAX_SHORT], "text": args.text[:MAX_TEXT], "wall": time.time()}
    if args.figure:
        figure = {"value": args.figure[:MAX_SHORT], "label": (args.label or "")[:MAX_SHORT]}
        out["figures"] = [{**figure, "unit": args.unit[:MAX_SHORT]} if args.unit else figure]
    return out


def parse(argv: list | None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Show a hint in the Sufler window.")
    parser.add_argument("text", help="the hint itself, one or two sentences")
    parser.add_argument("title", nargs="?", default="", help="optional heading, e.g. the question being answered")
    parser.add_argument("--figure", help="main figure, shown big, e.g. 61.7")
    parser.add_argument("--label", help="caption under the figure")
    parser.add_argument("--unit", help="unit next to the figure, e.g. %% or k$")
    args = parser.parse_args(argv)
    if not args.text.strip():
        parser.error("text must not be empty")
    if (args.label or args.unit) and not args.figure:
        parser.error("--label and --unit need --figure")
    return args


def main(argv: list | None = None, folder: pathlib.Path | None = None) -> int:
    args = parse(argv)
    folder = folder or current_session()
    if not folder.resolve().is_dir():
        print("error: no meeting is being recorded (sessions/current is missing)", file=sys.stderr)
        return 1
    with open(folder / "hints.jsonl", "a", encoding="utf-8") as f:
        f.write(json.dumps(row(args), ensure_ascii=False) + "\n")
    print("shown")
    return 0


if __name__ == "__main__":
    sys.exit(main())
