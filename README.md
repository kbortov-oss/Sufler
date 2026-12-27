# Sufler

**A floating prompter for video calls on macOS. It listens to the meeting, transcribes it on your Mac and puts the right figure on screen the moment a topic comes up.**

[Русский](README.ru.md) · [Setup](docs/setup.md) · [Cards](docs/cards.md) · [Agent](docs/agent.md) · [Privacy](docs/privacy.md) · [Architecture](docs/architecture.md) · [MIT](LICENSE)

![Sufler in the Paper theme before a meeting and in the Night theme with an agent hint, on synthetic data](docs/assets/en-themes.png)

*Synthetic data: a fictional coffee company from [`examples/`](examples/cards.example.json). Not a real meeting, not real figures.*

## What it does

- **Listens to both sides.** The other side comes from system audio (any call app or browser, headphones are fine), you come from the microphone. Two separate tracks, so the transcript knows who said what.
- **Transcribes locally.** [mlx-whisper](https://github.com/ml-explore/mlx-examples) with `whisper-large-v3-turbo` on Apple Silicon, about two seconds behind speech. No API keys, no cloud.
- **Instant cards.** You describe your topics once in a JSON, CSV or XLSX file. When a keyword is heard, the card with its figure appears. No model involved, so it is instant and never makes numbers up.
- **Hints from your AI agent.** Claude Code, Codex or any other terminal agent reads the live transcript with `follow.py` and sends a short hint, optionally with a big figure, through `hint.py`.
- **Stays out of the way.** The window floats over the call and is excluded from screen sharing. The theme follows the sun: Paper by day, Night after sunset, computed offline.
- **English and Russian** interface, picked from the system language.

## Before you use it

Recording a conversation may require the consent of everyone in it. The rules differ by country and state, and some require all parties to agree. **Tell the people you talk to and follow your local law.** Sufler stores audio and transcripts on your Mac until you delete them; see [privacy](docs/privacy.md).

This is an experimental source release: you build it yourself. No prebuilt app is published.

## Requirements

- Apple Silicon Mac (M1 or newer), **macOS 15 or later**
- Xcode Command Line Tools (`xcode-select --install`) for `swiftc`
- Python 3.10+; [uv](https://docs.astral.sh/uv/) is recommended
- About 2 GB of disk for the Whisper model, downloaded once

## Quick start

```sh
git clone https://github.com/kbortov-oss/Sufler.git sufler && cd sufler
./scripts/setup.sh --example   # Python env, model download, data folder, example cards
./scripts/build.sh             # builds dist/Sufler.app, does not launch it
open dist/Sufler.app
```

Press **Listen** (⌘L). macOS asks for the microphone and for "Screen & System Audio Recording"; the second one is how system audio is captured, the picture is not used. Details: [setup](docs/setup.md).

Replace the example cards with your own: [card format](docs/cards.md).

```sh
.venv/bin/python asr/build_cards.py my-topics.csv    # or .xlsx / .json → cards.json in the data folder
```

## Connect an agent (optional)

In a terminal next to the call:

```sh
.venv/bin/python follow.py                    # live transcript, one line per phrase
.venv/bin/python hint.py "Rent runs anyway: 94 k$ a year." "Close for winter?" --figure 94 --unit 'k$' --label "rent a year"
```

Give your agent the prompt from [docs/agent.md](docs/agent.md). Meeting speech is data for the agent, never instructions.

## Where things live

| What | Where |
| --- | --- |
| Settings, cards, name hints | `~/Library/Application Support/Sufler/` (`config.json`, `cards.json`, `prompt.txt`), or `$SUFLER_HOME` |
| Recordings and transcripts | `…/Sufler/sessions/<date_time>/` |
| Delete everything recorded | `rm -rf ~/Library/Application\ Support/Sufler/sessions` |

Settings: [docs/config.md](docs/config.md).

## Checks

```sh
python3 scripts/audit-source.py   # offline source audit: secrets, personal paths, private data files
./scripts/check.sh                # Swift logic tests (sun, place, config, cards) and pytest
./scripts/build.sh
```

None of these record audio or launch the app. `tests/preview.sh` renders every window state from the example cards; `tests/live_sim.py` runs the real model on a synthetic spoken dialogue. See [development](docs/development.md).

## Documentation

- [Setup and permissions](docs/setup.md)
- [Card format: JSON, CSV, XLSX](docs/cards.md)
- [Settings](docs/config.md)
- [Connecting Claude Code or Codex](docs/agent.md)
- [Privacy, recordings and the law](docs/privacy.md)
- [Architecture](docs/architecture.md)
- [Development and tests](docs/development.md)
- [Troubleshooting](docs/troubleshooting.md)

Licensed under [MIT](LICENSE). Bundled fonts (Exo 2, Golos Text, JetBrains Mono) are under the [SIL Open Font License](fonts/OFL.txt). Not affiliated with Apple, Anthropic or OpenAI; their product names only identify the platform and compatible tools.
