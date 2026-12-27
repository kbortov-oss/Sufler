import json

import pytest

from build_cards import build, main as build_main
from cards import COOLDOWN, CardError, load, match, number, validate
from conftest import ROOT

EXAMPLES = ROOT / "examples"


def titles(cards, text, now=0, shown=None):
    return [c["title"] for c in match(cards, text, now, shown or {})[0]]


@pytest.mark.parametrize("name", ["cards.example.json", "cards.example.ru.json"])
def test_examples_are_valid_and_grouped(name):
    cards = validate(json.loads((EXAMPLES / name).read_text(encoding="utf-8")))
    groups = {c["group"] for c in cards}
    assert 8 <= len(cards) <= 12 and 3 <= len(groups) <= 4
    known = {c["title"] for c in cards}
    assert all(p in known for c in cards for p in c["parts"])


def test_cards_match_keys_and_cooldown(tmp_path):
    path = tmp_path / "cards.json"
    path.write_text((EXAMPLES / "cards.example.json").read_text(encoding="utf-8"), encoding="utf-8")
    cards = load(path)
    assert "Old Mill café" in titles(cards, "And what about the Old Mill this month?")
    assert "Payroll" in titles(cards, "Salaries went up again")
    assert titles(cards, "Good morning everyone, can you hear me?") == []
    _, shown = match(cards, "old mill", 0, {})
    assert titles(cards, "old mill", 10, shown) == [] and titles(cards, "old mill", COOLDOWN + 1, shown)


def test_default_keys_come_from_title_and_short():
    card = validate([{"title": "Hiring plan", "short": "Hiring"}])[0]
    assert card["keys"] and card["figures"] == [] and card["group"] == ""


def test_missing_and_broken_files_give_no_cards(tmp_path, capsys):
    assert load(tmp_path / "nope.json") == []
    (tmp_path / "bad.json").write_text("{not json", encoding="utf-8")
    assert load(tmp_path / "bad.json") == [] and "ignored" in capsys.readouterr().err


@pytest.mark.parametrize("rows, reason", [
    ({"title": "x"}, "list"),
    ([{"text": "no title"}], "title"),
    ([{"title": "a"}, {"title": "a"}], "duplicate"),
    ([{"title": "a", "keys": ["("]}], "bad key"),
    ([{"title": "a", "figures": [{"label": "no value"}]}], "value"),
])
def test_invalid_cards_are_rejected_with_reason(rows, reason):
    with pytest.raises(CardError, match=reason):
        validate(rows)


def test_numbers_parse_in_both_notations():
    assert number("1 284,5") == 1284.5 and number("1,284.5") == 1284.5 and number("12%") == 12 and number("n/a") == 0


def test_csv_builds_same_shape_as_json(tmp_path):
    cards = build(EXAMPLES / "cards.example.csv")
    revenue = cards[0]
    assert revenue["figures"][0] == {"value": "1,284", "label": "revenue 2026", "unit": "k$"}
    assert [m["amount"] for m in revenue["months"]] == [118, 126, 171]
    assert revenue["keys"] == ["revenue", "turnover"]


def test_xlsx_is_read_from_first_sheet(tmp_path):
    openpyxl = pytest.importorskip("openpyxl")
    book = openpyxl.Workbook()
    book.active.append(["title", "group", "value", "label", "text"])
    book.active.append(["Rent", "Costs", 94, "a year", "Lease"])
    book.save(tmp_path / "cards.xlsx")
    assert build(tmp_path / "cards.xlsx")[0]["figures"][0]["value"] == "94"


def test_cli_writes_output_and_reports_errors(tmp_path, capsys):
    out = tmp_path / "cards.json"
    assert build_main([str(EXAMPLES / "cards.example.json"), "--out", str(out)]) == 0
    assert len(json.loads(out.read_text(encoding="utf-8"))) == 12
    (tmp_path / "x.txt").write_text("", encoding="utf-8")
    assert build_main([str(tmp_path / "x.txt"), "--out", str(out)]) == 1 and "unsupported" in capsys.readouterr().err
