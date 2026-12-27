# Settings

All settings live in one file, `config.json`, in the data folder (`~/Library/Application Support/Sufler` or `$SUFLER_HOME`). Every field is optional. A broken file is reported and ignored; defaults are used.

```json
{
 "language": "auto",
 "ui_language": "auto",
 "location": {"lat": null, "lon": null},
 "theme": "auto",
 "agent_name": "",
 "python": "",
 "model": "mlx-community/whisper-large-v3-turbo"
}
```

| Field | Default | Meaning |
| --- | --- | --- |
| `language` | `auto` | speech language for Whisper: `auto` detects it per phrase; or an ISO code such as `en`, `ru`, `de`, `es`. Fix it when you know the meeting language: detection on short phrases sometimes picks a wrong one |
| `ui_language` | `auto` | interface: `auto` follows the system language, or `en` / `ru` |
| `location` | time zone | coordinates for the sunrise/sunset theme, see below |
| `theme` | `auto` | `auto` follows the sun, or `paper` / `night` always |
| `agent_name` | `Agent` | label on agent hints, e.g. `Claude` or `Codex` |
| `python` | from build | Python that runs the worker; by default the `.venv` the app was built with |
| `model` | turbo | any mlx-whisper model already in the local cache |

Changes apply when the app is reopened. The worker reads `language` and `model` at the start of each recording.

## Theme by the sun

Sufler computes sunrise and sunset offline (NOAA formulas) and never uses Location Services. Coordinates come from, in order:

1. `location` in `config.json`, for example `{"lat": 48.86, "lon": 2.35}`;
2. the reference city of the system time zone, from `/usr/share/zoneinfo/zone.tab`. For most people this is within a few hundred kilometres, which moves sunset by minutes;
3. the UTC offset, on the equator, when the time zone is not listed: roughly 6:00 to 18:00 local time.

If the switch time feels wrong, set `location` to your city's coordinates, rounded to one decimal; that is enough. To force a theme for a single run: `open dist/Sufler.app --args --theme night` or `SUFLER_THEME=paper`.

## Name hints: prompt.txt

`prompt.txt` in the data folder is passed to Whisper as a vocabulary hint: names of people, products, places, jargon, as one comma-separated line. It improves spelling of those words. Keep it short (a few dozen words); a long prompt slows recognition and can leak into the transcript. Example with made-up names: [`examples/prompt.example.txt`](../examples/prompt.example.txt).

## Environment variables

| Variable | Use |
| --- | --- |
| `SUFLER_HOME` | data folder; read by the app, worker, `follow.py`, `hint.py`, `build_cards.py` |
| `SUFLER_PYTHON` | Python for the worker, beats `config.json` |
| `SUFLER_LANG` | interface language for one run (`en`/`ru`) |
| `SUFLER_THEME` | theme for one run (`paper`/`night`) |
