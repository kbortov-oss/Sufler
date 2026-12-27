# Privacy, recordings and the law

## What stays on your Mac

Everything Sufler itself does is local:

- audio is captured with ScreenCaptureKit and written to disk on this Mac;
- transcription runs on this Mac with mlx-whisper; the worker starts with `HF_HUB_OFFLINE=1`, so it does not contact Hugging Face during meetings;
- cards are matched with regular expressions, no model and no network;
- the sun theme is computed offline; Location Services are not used.

Sufler opens no network connections of its own. The only download is the model, once, during `scripts/setup.sh`.

**The exception is the agent you connect.** Claude Code, Codex and similar tools send what they read, including the transcript, to their model provider under your account and that provider's terms. Sufler cannot control this. If a meeting must not leave your Mac, do not run an agent for it; cards still work.

## What is stored and where

Data folder: `~/Library/Application Support/Sufler` (or `$SUFLER_HOME`), created with owner-only permissions.

| File | Content |
| --- | --- |
| `sessions/<date_time>/sys.f32`, `mic.f32` | raw audio of both sides, 16 kHz mono float32, about 460 MB per hour for both |
| `sessions/<date_time>/transcript.jsonl` | the transcript, one phrase per line |
| `sessions/<date_time>/hints.jsonl` | cards and hints shown during the meeting |
| `sessions/<date_time>/asr.log`, `asr.pos`, `asr.status`, `stopped` | worker log and position |
| `sessions/current` | link to the latest meeting |
| `sessions/agent.alive` | timestamp file touched by `follow.py` |
| `config.json`, `cards.json`, `prompt.txt` | your settings and data |

Nothing is deleted automatically. The window itself is excluded from screen sharing and screenshots taken by other apps (`NSWindow.sharingType = .none`), but anything you say is still in the recording.

## Deleting recordings

```sh
open ~/Library/Application\ Support/Sufler/sessions                 # look first
rm -rf ~/Library/Application\ Support/Sufler/sessions/2026-03-14_*   # one day
rm -rf ~/Library/Application\ Support/Sufler/sessions                # everything recorded
```

To keep a transcript but drop the audio: `rm ~/Library/Application\ Support/Sufler/sessions/*/*.f32`.

Also delete any copies your agent made (for example a `follow.py` log in `/tmp`) and, if needed, the agent's own conversation history.

## The law

Recording a conversation is regulated differently around the world. Some places allow recording with the consent of one participant (you); others require **every** participant to agree; workplace, client and data-protection rules (such as the GDPR in the EU) add their own duties, including telling people what is stored and for how long.

This document is not legal advice. Before using Sufler:

- tell the people in the meeting that it is being transcribed, and stop if someone objects;
- follow your employer's and your clients' policies;
- keep recordings no longer than you need, and delete them when asked.

You are responsible for how you use Sufler.
