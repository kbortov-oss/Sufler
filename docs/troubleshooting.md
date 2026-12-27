# Troubleshooting

**"No system audio" / the other side is not transcribed.** Enable Sufler in System Settings → Privacy & Security → Screen & System Audio Recording, then quit and reopen it. After a rebuild macOS may need the permission again.

**"Transcription is not set up".** The app did not find Python or the worker. Run `./scripts/setup.sh`, then `./scripts/build.sh`. If you moved the repository, set `"python"` in `config.json` to the full path of `.venv/bin/python`.

**"Getting ready" never ends.** Look at `asr.log` in the latest session folder (`open ~/Library/Application\ Support/Sufler/sessions/current`). A message about a missing model means it was never downloaded: run `./scripts/setup.sh` while online.

**The microphone is silent.** Check the input device in System Settings → Sound. When the default microphone changes during a call, Sufler reconnects by itself and shows a warning.

**My own voice appears as "them".** You are on speakers and the call app does not cancel echo. Sufler drops microphone phrases that repeat the other side, but headphones work best.

**Wrong language or strange words.** Set `"language"` in `config.json` (for example `"en"`). Put names and jargon into `prompt.txt`.

**A card never fires.** Its keys must match the words as Whisper writes them. Run `follow.py --all` on a past meeting to see the exact text, then adjust `keys` (stems, `\b`, variants). A card repeats only after 45 seconds.

**Cards do not show up at all.** `cards.json` must be a JSON list. Check it with `.venv/bin/python asr/build_cards.py ~/Library/Application\ Support/Sufler/cards.json --out /tmp/check.json`; errors name the card and the reason.

**The theme switches at the wrong time.** Set `location` in `config.json`, see [settings](config.md).

**"Agent not connected".** `follow.py` is not running for the same data folder. Check that the app and the agent use the same `SUFLER_HOME`.
