import json

import pytest

import follow
import hint
from home import load_config, read_prompt, whisper_language


def test_hint_with_figure_writes_card_like_row(tmp_path, capsys):
    assert hint.main(["Yes, about a third.", "Can we pause Old Mill?", "--figure", "271", "--label", "revenue", "--unit", "k$"], tmp_path) == 0
    row = json.loads((tmp_path / "hints.jsonl").read_text(encoding="utf-8"))
    assert row["kind"] == "hint" and row["title"] == "Can we pause Old Mill?"
    assert row["figures"] == [{"value": "271", "label": "revenue", "unit": "k$"}]
    assert capsys.readouterr().out.strip() == "shown"


def test_plain_hint_has_no_figures(tmp_path):
    hint.main(["Just say no."], tmp_path)
    assert "figures" not in json.loads((tmp_path / "hints.jsonl").read_text(encoding="utf-8"))


def test_hint_needs_a_meeting(tmp_path, capsys):
    assert hint.main(["text"], tmp_path / "missing") == 1 and "no meeting" in capsys.readouterr().err


def test_label_without_figure_is_an_error(tmp_path):
    with pytest.raises(SystemExit):
        hint.main(["text", "--label", "x"], tmp_path)


def test_follow_formats_lines_and_keeps_partial_ones():
    assert follow.stamp({"t": 75.4, "who": "them", "text": "Hi"}) == "[1:15] them: Hi"
    assert follow.complete_lines(b'{"a":1}\n{"b"') == b'{"a":1}\n'


def test_config_defaults_and_broken_file(tmp_path, capsys):
    assert load_config(tmp_path / "none.json")["language"] == "auto"
    (tmp_path / "c.json").write_text("[1]", encoding="utf-8")
    assert load_config(tmp_path / "c.json")["model"].startswith("mlx-community/") and "ignored" in capsys.readouterr().err
    (tmp_path / "c.json").write_text('{"language": "en"}', encoding="utf-8")
    assert whisper_language(load_config(tmp_path / "c.json")) == "en"


@pytest.mark.parametrize("value, expected", [("auto", None), ("", None), ("RU", "ru"), ("../etc", None)])
def test_whisper_language(value, expected):
    assert whisper_language({"language": value}) == expected


def test_home_follows_environment(tmp_path, monkeypatch):
    import home
    monkeypatch.setenv("SUFLER_HOME", str(tmp_path))
    assert home.home() == tmp_path and home.current_session() == tmp_path / "sessions/current"
    assert read_prompt() == ""
    (tmp_path / "prompt.txt").write_text(" Names \n", encoding="utf-8")
    assert read_prompt() == "Names"
