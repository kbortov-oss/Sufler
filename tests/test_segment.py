import numpy as np

from segment import FRAME, MAX_FRAMES, SR, Segmenter
from cards import is_echo

rng = np.random.default_rng(1)


def talk(seconds):
    return rng.normal(0, 0.05, int(seconds * SR)).astype(np.float32)


def quiet(seconds, level=0.0002):
    return rng.normal(0, level, int(seconds * SR)).astype(np.float32)


def run(audio, step=1600):
    g, out = Segmenter(), []
    for i in range(0, len(audio), step):
        out += g.feed(audio[i:i + step])
    return out + g.flush()


def test_two_phrases_are_split_by_pause():
    out = run(np.concatenate([quiet(2), talk(2), quiet(1), talk(1.5), quiet(1)]))
    assert len(out) == 2 and abs(out[0][0] - 2) < 0.4 and abs(out[1][0] - 5) < 0.4


def test_silence_and_digital_zero_give_nothing():
    assert run(quiet(5)) == [] and run(np.zeros(5 * SR, np.float32)) == []


def test_click_is_ignored():
    assert run(np.concatenate([quiet(1), talk(0.06), quiet(2)])) == []


def test_long_speech_is_cut_and_nothing_lost():
    out = run(talk(30))
    assert len(out) >= 3
    assert max(len(a) for _, a in out) <= MAX_FRAMES * FRAME
    assert abs(sum(len(a) for _, a in out) - 30 * SR) <= FRAME


def test_speech_over_steady_noise():
    assert len(run(np.concatenate([quiet(4, 0.004), talk(2), quiet(2, 0.004)]))) == 1


def test_echo_detected_and_real_answer_kept():
    assert is_echo("how much did the old mill make", ["How much did the Old Mill make?"])
    assert not is_echo("about two hundred seventy", ["How much did the Old Mill make?"])
