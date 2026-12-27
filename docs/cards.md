# Card format

Cards are the instant part of Sufler: a keyword is heard, the card's figure is on screen. They live in `cards.json` in the data folder. The app and the transcription worker read it at start.

## Fields

| Field | Required | Meaning |
| --- | --- | --- |
| `title` | yes | unique name; also used by `parts` |
| `short` | no | short heading on screen; defaults to `title` |
| `group` | no | group on the start screen; groups keep the order of first appearance, cards without a group go to "Other" |
| `keys` | no | list of regular expressions matched against each phrase, case-insensitive, `ё` = `е`. Default: the title and short as plain text |
| `figures` | no | list of `{ "value", "label", "unit" }`. The first is the big figure; the next two are shown as cells. `value` is text, written the way you want to see it |
| `months` | no | list of `{ "label", "value", "amount" }` for a small bar chart. `amount` is optional, taken from `value` when missing |
| `parts` | no | titles of other cards this one is made of, shown as a list on the card |
| `text` | no | one or two short sentences |

A card is shown again only after 45 seconds. The first four cards that have a figure form the "Frequent" grid, so put the most asked ones first.

```json
[
 {
  "title": "Harbor Street café",
  "short": "Harbor Street",
  "group": "Cafés",
  "keys": ["harbou?r street", "harbou?r"],
  "figures": [
   {"value": "402", "unit": "k$", "label": "revenue"},
   {"value": "640", "label": "cups a day"}
  ],
  "months": [{"label": "Oct", "value": "36"}, {"label": "Nov", "value": "38"}, {"label": "Dec", "value": "52"}],
  "text": "Lease renewal is due in March."
 }
]
```

Full examples: [`examples/cards.example.json`](../examples/cards.example.json) (English) and [`examples/cards.example.ru.json`](../examples/cards.example.ru.json) (Russian), both about a fictional coffee company.

## Keys that work

- Use word stems, not whole words, for inflected languages: `"выручк"` matches every form of «выручка».
- Add `\b` for short words: `"\\brent\\b"` will not fire on "parent". In JSON a backslash is written twice.
- Whisper writes numbers as digits ("270,000"), so match words around numbers rather than spelled-out numbers.
- Names Whisper may misspell: add variants (`"harbou?r"`) and put the correct spelling into `prompt.txt` (see [settings](config.md)).

## From a table: CSV or XLSX

```sh
.venv/bin/python asr/build_cards.py topics.csv            # writes $SUFLER_HOME/cards.json
.venv/bin/python asr/build_cards.py topics.xlsx --out /tmp/cards.json
```

One row per card, a header row with these columns (any order, only `title` is required):

`title, short, group, keys, text, value, label, unit, value2, label2, unit2, value3, label3, unit3, months, parts`

- `keys` and `parts` are separated by `;`
- `months` is written as `Oct=118; Nov=126; Dec=171`
- XLSX: the first sheet is read, formulas are read as their last computed values

Example: [`examples/cards.example.csv`](../examples/cards.example.csv). A `.json` file passed to `build_cards.py` is checked and normalised the same way.

Errors are reported with the card name and the reason (missing title, duplicate title, broken regular expression, figure without a value) and nothing is written. If `cards.json` itself is broken, the app and the worker report it and start with no cards; listening and agent hints still work.

## Keep your cards private

Your real `cards.json` is usually confidential. It lives in the data folder, outside the repository. The repository's `.gitignore` and `scripts/audit-source.py` refuse `cards.json`, `cards.csv`, `cards.xlsx` and `prompt.txt` anywhere except `examples/`.
