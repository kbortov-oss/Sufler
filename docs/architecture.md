# Architecture

```text
 call app ──system audio──┐                       ┌── cards.json (your topics)
                          ▼                       ▼
 microphone ──▶ Sufler.app (SwiftUI) ──files──▶ asr/worker.py (mlx-whisper) ──▶ transcript.jsonl
                 ▲  Recorder: sys.f32, mic.f32                    │              hints.jsonl (cards)
                 │                                                ▼
                 └──── reads transcript.jsonl + hints.jsonl ◀── hint.py ◀── your agent ◀── follow.py
```

Everything talks through plain files in one session folder. No sockets, no server, no IPC framework: any part can crash and restart without losing the meeting, and an agent needs nothing but a shell.

## Swift app (`app/`)

| File | Role |
| --- | --- |
| `main.swift` | floating `NSPanel`: above other windows, on all Spaces, `sharingType = .none` |
| `Recorder.swift` | ScreenCaptureKit stream with `capturesAudio` and `captureMicrophone`. Converts both to 16 kHz mono float32 and appends to `sys.f32` / `mic.f32`. Gaps are padded with silence so both files share one clock. Reconnects when the stream drops or the default microphone changes |
| `Session.swift` | start/stop, permissions, launches and restarts the worker, tails the jsonl files, card and hint models |
| `Home.swift` | data folder, `config.json`, where Python and the worker are |
| `Topics.swift` | groups, frequent cards, search, figure formatting |
| `Sun.swift`, `Place.swift`, `ThemeClock.swift` | offline sunrise/sunset, coordinates without geolocation, theme switching |
| `Strings.swift` | every user-facing string in English and Russian |
| `Panel.swift`, `Before.swift`, `Meeting.swift`, `Stage.swift`, `Controls.swift`, `Notices.swift`, `Theme.swift`, `Icons.swift`, `Fonts.swift` | views and design tokens |

The app is built with plain `swiftc` (no Xcode project, no packages). `scripts/build.sh` copies the Python worker, fonts and icon into the bundle.

## Transcription (`asr/`)

- `segment.py` cuts each track into phrases at pauses (0.6 s of silence; long speech is cut at the quietest point after 9 s). The noise floor adapts, clicks are dropped. Pure logic, fully unit-tested.
- `worker.py` reads both files as they grow, transcribes each phrase with Whisper (fixed or auto language, `prompt.txt` as vocabulary), drops known hallucinations, filters microphone echo of the other side, writes `transcript.jsonl`, and matches cards into `hints.jsonl`. Its read position is saved atomically after every pass, so a restarted worker continues exactly where the previous one stopped (`tests/restart_sim.py`).
- `cards.py` validates cards and matches them; `build_cards.py` converts CSV/XLSX/JSON.
- `home.py` is shared by the worker and the agent scripts: data folder and config.

## Session folder

```text
sessions/2026-03-14_10-02-11/
  sys.f32  mic.f32         audio, appended by the app
  transcript.jsonl         {"t": seconds, "who": "them"|"me", "text", "ms", "wall"}
  hints.jsonl              {"kind": "card"|"hint", "title", "text", "figures", ...}
  asr.status               "ready" once the model is loaded, "done" at the end
  asr.pos  asr.log         worker position and log
  stopped                  created by the app when recording stops
sessions/current           symlink to the latest session
sessions/agent.alive       touched by follow.py every 0.3 s
```

## Why these choices

- **Two tracks instead of diarisation.** System audio is the other side, the microphone is you: no speaker model, no mistakes about who spoke.
- **Cards without a model.** Figures on screen must be exact. Regular expressions over the transcript are instant and cannot invent a number. The agent is optional and clearly labelled.
- **Files as the interface.** They survive crashes, are easy to inspect and delete, and let any agent connect with two commands.
