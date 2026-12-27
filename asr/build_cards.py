"""Builds cards.json from your own file: build_cards.py FILE [--out PATH].

FILE can be .json (checked and normalised), .csv or .xlsx (first sheet, header row).
Table columns: title, short, group, keys, text, value, label, unit, value2, label2, unit2,
value3, label3, unit3, months, parts. `keys` and `parts` are separated by ';',
`months` is 'Jan=12.5; Feb=14; Mar=9'. Only `title` is required.
Default output: cards.json in the Sufler data folder ($SUFLER_HOME).
"""
import argparse
import csv
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from cards import CardError, number, validate  # noqa: E402
from home import home  # noqa: E402

FIGURE_SLOTS = ("", "2", "3")


def split(cell: str) -> list:
    return [p.strip() for p in str(cell or "").split(";") if p.strip()]


def months(cell: str) -> list:
    out = []
    for part in split(cell):
        label, sep, value = part.partition("=")
        if not sep:
            raise CardError(f"months must look like 'Jan=12; Feb=14', got {part!r}")
        out.append({"label": label.strip(), "value": value.strip(), "amount": number(value)})
    return out


def from_row(row: dict) -> dict:
    """One table row -> one raw card. Empty cells are left out."""
    row = {str(k).strip().lower(): ("" if v is None else str(v).strip()) for k, v in row.items() if k}
    figures = [{"value": row.get(f"value{s}", ""), "label": row.get(f"label{s}", ""), "unit": row.get(f"unit{s}", "")}
               for s in FIGURE_SLOTS if row.get(f"value{s}")]
    card = {"title": row.get("title", ""), "short": row.get("short", ""), "group": row.get("group", ""),
            "text": row.get("text", ""), "figures": [{k: v for k, v in f.items() if v} for f in figures],
            "keys": split(row.get("keys")), "months": months(row.get("months")), "parts": split(row.get("parts"))}
    return {k: v for k, v in card.items() if v}


def read_table(path: pathlib.Path) -> list:
    if path.suffix.lower() == ".csv":
        with open(path, newline="", encoding="utf-8-sig") as f:
            return [from_row(r) for r in csv.DictReader(f) if any((v or "").strip() for v in r.values())]
    import openpyxl  # optional dependency, only for .xlsx

    sheet = openpyxl.load_workbook(path, data_only=True, read_only=True).worksheets[0]
    rows = list(sheet.iter_rows(values_only=True))
    if not rows:
        return []
    header = [str(h or "").strip() for h in rows[0]]
    return [from_row(dict(zip(header, r))) for r in rows[1:] if any(c not in (None, "") for c in r)]


def build(path: pathlib.Path) -> list:
    suffix = path.suffix.lower()
    if suffix == ".json":
        raw = json.loads(path.read_text(encoding="utf-8"))
    elif suffix in (".csv", ".xlsx"):
        raw = read_table(path)
    else:
        raise CardError(f"unsupported file type {suffix!r}: use .json, .csv or .xlsx")
    return validate(raw)


def main(argv: list | None = None) -> int:
    parser = argparse.ArgumentParser(description="Build Sufler cards.json from JSON, CSV or XLSX.")
    parser.add_argument("file", type=pathlib.Path)
    parser.add_argument("--out", type=pathlib.Path, default=None, help="default: $SUFLER_HOME/cards.json")
    args = parser.parse_args(argv)
    try:
        cards = build(args.file)
    except (OSError, json.JSONDecodeError, CardError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    out = args.out or home() / "cards.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(cards, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(cards)} cards -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
