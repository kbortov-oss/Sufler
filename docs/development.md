# Development and tests

```sh
./scripts/setup.sh                 # .venv with mlx-whisper; or for tests only:
uv venv .venv && uv pip install --python .venv/bin/python -r requirements-dev.txt
```

## Offline checks (also in CI)

```sh
python3 scripts/audit-source.py    # source audit
./scripts/check.sh                 # Swift tests (tests/swift) + pytest (tests/*.py)
./scripts/build.sh                 # build without launching
```

`check.sh` runs with `SUFLER_HOME` pointing into `.build/`, so it never reads your real data. Nothing records audio or needs permissions.

- `tests/swift/main.swift`: sunrise and sunset against published tables for London, polar day and night, zone.tab parsing, the UTC fallback, config parsing, language choice, grouping and search.
- `tests/test_segment.py`: phrase cutting and echo detection.
- `tests/test_cards.py`: example files, validation errors, keys and cooldown, CSV and XLSX import.
- `tests/test_tools.py`: `hint.py`, `follow.py`, config and data folder.

## With the model (local only)

```sh
.venv/bin/python tests/live_sim.py .build/live                      # synthetic spoken dialogue, real worker
.venv/bin/python tests/restart_sim.py .build/live .build/restart    # crash in the middle, nothing lost or repeated
```

`live_sim.py` voices a made-up conversation with macOS `say`, writes it into the session files at speaking speed with simulated speaker echo, and prints each phrase with its delay and the cards it triggered.

## Screenshots

```sh
./tests/preview.sh .build/shots en      # or ru
```

Renders 8 window states × 2 themes from the example cards, with `SUFLER_HOME` in `.build/`. Needs Screen Recording permission for your terminal (it captures one window). The README images in `docs/assets/` come from here. They must only ever show example data.

## Audit and private data

`scripts/audit-source.py` fails on credential-like tokens, private keys, personal home paths, personal email addresses, and private runtime files (`sessions/`, audio, jsonl, logs, and `cards.json`/`cards.csv`/`cards.xlsx`/`prompt.txt`/`config.json` outside `examples/`). `--history` checks every commit too.

If you fork Sufler from your own private build, list your confidential words and figures in `.private/denylist.txt` (git-ignored), one per line:

```text
stem acmecorp        any word starting with it
word secret          the whole word only
phrase project x     a sequence of words
number 1 234,5       a number; ',' and '.' are equal, spaces ignored
```

The audit then refuses any file or commit containing them, without printing the match.

## Style

Small files (under 400 lines), comments in English, user-facing strings only through `Strings.swift`. Commit messages: `feat: …`, `fix: …`, `docs: …`, `test: …`, `chore: …`.
