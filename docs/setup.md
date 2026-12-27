# Setup and permissions

## 1. Install

```sh
./scripts/setup.sh            # or: ./scripts/setup.sh --example
```

The script:

1. creates `.venv` in the repository (with `uv` when available, otherwise `python3 -m venv`) and installs `requirements.txt`;
2. downloads `mlx-community/whisper-large-v3-turbo` into the Hugging Face cache (`~/.cache/huggingface`). This is the only network access. During meetings the worker runs with `HF_HUB_OFFLINE=1`;
3. creates the data folder `~/Library/Application Support/Sufler` (owner-only access) and copies `examples/config.example.json` to `config.json` if there is none;
4. with `--example`, installs the fictional example cards and name hints, but only when you have no `cards.json` yet.

Set `SUFLER_HOME` before running it to keep data elsewhere. The app reads the same variable.

## 2. Build

```sh
./scripts/build.sh
```

Produces `dist/Sufler.app` (bundle id `local.sufler`, ad-hoc signed, Apple Silicon, macOS 15+). The path to `.venv/bin/python` is written into the app's `Info.plist`, so keep the repository where it is, or set `"python"` in `config.json`. Copy the app to `~/Applications` if you like.

## 3. Permissions

On the first **Listen** macOS asks for:

| Permission | Why |
| --- | --- |
| Microphone | your side of the conversation |
| Screen & System Audio Recording | the other side, through system audio. Sufler asks ScreenCaptureKit for a 2×2 pixel picture every 5 seconds only because audio cannot be captured without it; the picture is discarded |

If you refused, open **System Settings → Privacy & Security** and enable Sufler in both lists, then reopen the app. **Rebuilding changes the ad-hoc signature, and macOS may ask again.** Do not rebuild right before an important call.

## 4. First meeting

1. Start the call, open Sufler, press **Listen** (⌘L).
2. "Getting ready" lasts about ten seconds while the model loads.
3. Talk. Cards appear when their keywords are heard. ⌘K searches cards by hand.
4. The square button stops recording. The window's close button only hides it; recording continues.

<p>
<img src="assets/en-night-listening.png" width="250" alt="Listening: live waves of both sides and the dialogue, synthetic data">
<img src="assets/en-paper-picked.png" width="250" alt="A card picked by hand: big figure, months and breakdown, synthetic data">
<img src="assets/en-paper-no-audio.png" width="250" alt="Missing system audio permission with a button to open Settings, synthetic data">
</p>

*Screens rendered from the fictional example cards with `tests/preview.sh`; not a real meeting.*

## Uninstall

```sh
rm -rf dist/Sufler.app ~/Applications/Sufler.app
rm -rf ~/Library/Application\ Support/Sufler          # settings, cards and all recordings
rm -rf ~/.cache/huggingface/hub/models--mlx-community--whisper-large-v3-turbo
tccutil reset Microphone local.sufler; tccutil reset ScreenCapture local.sufler
```
