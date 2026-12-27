# Changelog

## 0.1.0 (unreleased)

First public source release.

- Floating window over video calls, hidden from screen sharing; Paper and Night themes switched by the sun, computed offline.
- Two-track capture through ScreenCaptureKit: system audio for the other side, microphone for you; reconnects on device changes.
- Local transcription with mlx-whisper (`whisper-large-v3-turbo`), configurable or automatic language, crash-safe worker.
- Instant cards from your own JSON, CSV or XLSX file, with groups, secondary figures, monthly bars and breakdowns.
- Agent protocol: `follow.py` streams the transcript, `hint.py` shows a hint, optionally with a big figure (`--figure`, `--label`, `--unit`).
- `config.json` for speech and interface language, coordinates, theme, agent label, Python path and model.
- English and Russian interface, chosen by the system language.
- Offline source audit, Swift and Python tests, CI on macOS.
