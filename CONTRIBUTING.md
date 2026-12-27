# Contributing

Issues and pull requests are welcome.

1. Run `python3 scripts/audit-source.py`, `./scripts/check.sh` and `./scripts/build.sh` before opening a pull request. CI runs the same.
2. Never attach real meeting audio, transcripts, `cards.json` or screenshots with real data to issues or pull requests. Reproduce with the example cards or `tests/live_sim.py`.
3. Keep files small and focused. User-facing text goes through `app/Strings.swift` in both English and Russian.
4. Logic changes come with tests: Swift in `tests/swift/main.swift`, Python in `tests/`.
5. Commit messages: `feat: …`, `fix: …`, `docs: …`, `test: …`, `chore: …`.

New interface languages are welcome: add the strings to `Strings.swift` and a `.lproj` entry in `scripts/build.sh`.
