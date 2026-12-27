"""Where Sufler keeps its data and how config.json is read.

Data folder: $SUFLER_HOME, otherwise ~/Library/Application Support/Sufler.
It holds config.json, cards.json, prompt.txt and sessions/.
"""
import json
import os
import pathlib
import sys

DEFAULT_HOME = pathlib.Path.home() / "Library/Application Support/Sufler"
DEFAULTS = {
    "language": "auto",
    "model": "mlx-community/whisper-large-v3-turbo",
}
LANGUAGE_CODE_MAX = 3


def home() -> pathlib.Path:
    raw = os.environ.get("SUFLER_HOME", "").strip()
    return pathlib.Path(raw).expanduser() if raw else DEFAULT_HOME


def sessions() -> pathlib.Path:
    return home() / "sessions"


def current_session() -> pathlib.Path:
    return sessions() / "current"


def load_config(path: pathlib.Path | None = None) -> dict:
    """config.json merged over defaults. A broken file is reported and ignored, never fatal."""
    path = path or home() / "config.json"
    if not path.exists():
        return dict(DEFAULTS)
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        print(f"sufler: config.json ignored: {error}", file=sys.stderr)
        return dict(DEFAULTS)
    if not isinstance(raw, dict):
        print("sufler: config.json ignored: top level must be an object", file=sys.stderr)
        return dict(DEFAULTS)
    return {**DEFAULTS, **{k: v for k, v in raw.items() if not k.startswith("_")}}


def whisper_language(config: dict) -> str | None:
    """'auto' or empty means detect per phrase; otherwise an ISO code such as 'en' or 'ru'."""
    value = str(config.get("language") or "auto").strip().lower()
    if value == "auto":
        return None
    if not value.isalpha() or len(value) > LANGUAGE_CODE_MAX:
        print(f"sufler: unknown language {value!r}, using auto", file=sys.stderr)
        return None
    return value


def read_prompt(path: pathlib.Path | None = None) -> str:
    """Optional vocabulary hint for the recogniser (names, products). Empty when absent."""
    path = path or home() / "prompt.txt"
    return path.read_text(encoding="utf-8").strip() if path.exists() else ""
