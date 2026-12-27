"""Instant cards: a keyword is heard, its figure appears on screen. No model involved.

Card format (cards.json is a list of these):
  title    required, unique
  short    optional short heading
  group    optional group on the start screen
  keys     optional list of regular expressions; default: the title and short as plain text
  figures  optional list of {value, label, unit?}; the first one is the big figure
  months   optional list of {label, value, amount?} for a small bar chart
  parts    optional list of other card titles this one is made of
  text     optional one or two sentences
"""
import difflib
import json
import re
import sys

COOLDOWN = 45.0
ECHO_RATIO = 0.6
ECHO_MIN_LENGTH = 12
FIELDS = ("title", "short", "group", "keys", "figures", "months", "parts", "text")


class CardError(ValueError):
    pass


def normal(text: str) -> str:
    return text.lower().replace("ё", "е")


def number(value) -> float:
    """'1 234,5' or '1,234.5' or '12%' -> float; 0 when there is no number."""
    digits = re.sub(r"[^\d,.\-]", "", str(value))
    if "," in digits and "." in digits:
        digits = digits.replace(",", "")
    try:
        return float(digits.replace(",", "."))
    except ValueError:
        return 0.0


def _figure(raw, where: str) -> dict:
    if not isinstance(raw, dict) or not str(raw.get("value", "")).strip():
        raise CardError(f"{where}: every figure needs a value")
    out = {"value": str(raw["value"]).strip(), "label": str(raw.get("label", "")).strip()}
    return {**out, "unit": str(raw["unit"]).strip()} if raw.get("unit") else out


def _month(raw, where: str) -> dict:
    if not isinstance(raw, dict) or "label" not in raw or "value" not in raw:
        raise CardError(f"{where}: every month needs label and value")
    amount = raw.get("amount")
    return {"label": str(raw["label"]), "value": str(raw["value"]),
            "amount": float(amount) if isinstance(amount, (int, float)) else number(raw["value"])}


def _keys(raw: dict, where: str) -> list:
    keys = raw.get("keys") or [re.escape(normal(t)) for t in {raw["title"], raw.get("short") or raw["title"]}]
    if isinstance(keys, str):
        keys = [keys]
    for key in keys:
        try:
            re.compile(key)
        except re.error as error:
            raise CardError(f"{where}: bad key {key!r}: {error}") from error
    return [str(k) for k in keys]


def clean(raw, index: int = 0) -> dict:
    """One card checked and normalised. Raises CardError with a readable reason."""
    where = f"card {index + 1}"
    if not isinstance(raw, dict) or not str(raw.get("title", "")).strip():
        raise CardError(f"{where}: title is required")
    raw = {**raw, "title": str(raw["title"]).strip()}
    where = f"card {raw['title']!r}"
    unknown = set(raw) - set(FIELDS)
    if unknown:
        print(f"sufler: {where}: unknown fields ignored: {', '.join(sorted(unknown))}", file=sys.stderr)
    card = {
        "title": raw["title"],
        "short": str(raw.get("short") or raw["title"]).strip(),
        "group": str(raw.get("group") or "").strip(),
        "keys": _keys(raw, where),
        "figures": [_figure(f, where) for f in raw.get("figures") or []],
        "months": [_month(m, where) for m in raw.get("months") or []],
        "parts": [str(p) for p in raw.get("parts") or []],
        "text": str(raw.get("text") or "").strip(),
    }
    return card


def validate(rows) -> list:
    if not isinstance(rows, list):
        raise CardError("cards file must be a JSON list")
    cards = [clean(r, i) for i, r in enumerate(rows)]
    titles = [c["title"] for c in cards]
    dupes = sorted({t for t in titles if titles.count(t) > 1})
    if dupes:
        raise CardError(f"duplicate titles: {', '.join(dupes)}")
    return cards


def load(path) -> list:
    """Cards ready for matching. A missing file means no cards; a broken one is reported."""
    if not path.exists():
        return []
    try:
        cards = validate(json.loads(path.read_text(encoding="utf-8")))
    except (json.JSONDecodeError, CardError) as error:
        print(f"sufler: {path.name} ignored: {error}", file=sys.stderr)
        return []
    return [{**c, "re": re.compile("|".join(f"(?:{k})" for k in c["keys"]), re.I)} for c in cards]


def match(cards: list, text: str, now: float, shown: dict) -> tuple:
    """Cards for a phrase; shown maps title -> when it was shown. Returns (cards, new shown)."""
    t = normal(text)
    hits = [c for c in cards if c["re"].search(t) and now - shown.get(c["title"], -1e9) > COOLDOWN]
    return hits, {**shown, **{c["title"]: now for c in hits}}


def is_echo(text: str, others: list) -> bool:
    """The microphone heard the speakers: the same phrase already came from the other side."""
    a = normal(text)
    return any(difflib.SequenceMatcher(None, a, normal(o)).ratio() > ECHO_RATIO
               or (len(a) > ECHO_MIN_LENGTH and a in normal(o)) for o in others)
