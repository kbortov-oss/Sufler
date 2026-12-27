#!/usr/bin/env bash
# One-time setup: Python environment, the Whisper model, the data folder.
#   scripts/setup.sh             set up, keep existing data
#   scripts/setup.sh --example   also install the example cards (only if you have no cards.json yet)
# The model download is the only network access. After it, recording works offline.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HOME_DIR="${SUFLER_HOME:-$HOME/Library/Application Support/Sufler}"
MODEL="mlx-community/whisper-large-v3-turbo"
[[ "$(uname -m)" == arm64 ]] || { echo "Sufler needs Apple Silicon (arm64)." >&2; exit 1; }

if [[ ! -x "$ROOT/.venv/bin/python" ]]; then
  if command -v uv >/dev/null; then uv venv -q "$ROOT/.venv" --python 3.12
  else python3 -m venv "$ROOT/.venv"; fi
fi
if command -v uv >/dev/null; then uv pip install -q --python "$ROOT/.venv/bin/python" -r "$ROOT/requirements.txt"
else "$ROOT/.venv/bin/python" -m pip install -q -r "$ROOT/requirements.txt"; fi

echo "Checking the model $MODEL (about 1.6 GB on first run)..."
"$ROOT/.venv/bin/python" -c "from huggingface_hub import snapshot_download; snapshot_download('$MODEL')" >/dev/null

mkdir -p "$HOME_DIR/sessions"; chmod 700 "$HOME_DIR" "$HOME_DIR/sessions"
[[ -f "$HOME_DIR/config.json" ]] || cp "$ROOT/examples/config.example.json" "$HOME_DIR/config.json"
if [[ "${1:-}" == "--example" && ! -f "$HOME_DIR/cards.json" ]]; then
  cp "$ROOT/examples/cards.example.json" "$HOME_DIR/cards.json"
  cp "$ROOT/examples/prompt.example.txt" "$HOME_DIR/prompt.txt"
  echo "Example cards installed (a fictional coffee company)."
fi
echo "Data folder: $HOME_DIR"
echo "Next: ./scripts/build.sh, then open dist/Sufler.app"
