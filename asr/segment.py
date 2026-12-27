"""Splits an audio stream into phrases at pauses. Pure logic: no model, no files."""
from dataclasses import dataclass, field

import numpy as np

SR = 16000
FRAME = 480                 # 30 ms
PRE_ROLL = 8                # frames kept before speech starts
END_SILENCE = 20            # silent frames that close a phrase: 0.6 s
MIN_SPEECH = 8              # speech frames needed, otherwise it is a click
MAX_FRAMES = 300            # 9 s: long speech is cut, we do not wait for the end
CUT_WINDOW = 80             # where to look for a quiet place to cut
ABS_LEVEL, OVER_NOISE = 0.0012, 3.0
NOISE_FRAMES = 1000


@dataclass
class Segmenter:
    base: int = 0                                   # index of the first frame in buf
    buf: list = field(default_factory=list)
    levels: list = field(default_factory=list)
    noise: list = field(default_factory=list)
    rest: np.ndarray = field(default_factory=lambda: np.zeros(0, np.float32))

    def threshold(self):
        floor = float(np.percentile(self.noise, 15)) if len(self.noise) > 30 else 0.0
        return max(ABS_LEVEL, min(floor * OVER_NOISE, 0.02))

    def feed(self, samples):
        """Takes new audio, returns finished phrases: [(start_seconds, audio)]."""
        data = np.concatenate([self.rest, samples])
        whole = len(data) // FRAME * FRAME
        self.rest = data[whole:]
        out = []
        for frame in data[:whole].reshape(-1, FRAME):
            level = float(np.sqrt(np.mean(frame ** 2)))
            self.noise = (self.noise + [level])[-NOISE_FRAMES:] if level > 0 else self.noise
            self.buf.append(frame)
            self.levels.append(level)
            done = self._step()
            if done:
                out.append(done)
        return out

    def flush(self):
        done = self._take(len(self.buf)) if self._speech_count() >= MIN_SPEECH else None
        return [done] if done else []

    def _speech_count(self):
        t = self.threshold()
        return sum(v > t for v in self.levels)

    def _step(self):
        t = self.threshold()
        if not any(v > t for v in self.levels):
            self._drop(max(0, len(self.buf) - PRE_ROLL))
            return None
        if len(self.levels) >= END_SILENCE and all(v <= t for v in self.levels[-END_SILENCE:]):
            if self._speech_count() < MIN_SPEECH:
                self._drop(len(self.buf) - PRE_ROLL)
                return None
            return self._take(len(self.buf))
        if len(self.buf) >= MAX_FRAMES:
            tail = self.levels[-CUT_WINDOW:]
            return self._take(len(self.buf) - CUT_WINDOW + int(np.argmin(tail)) + 1)
        return None

    def _drop(self, n):
        self.buf, self.levels, self.base = self.buf[n:], self.levels[n:], self.base + n

    def _take(self, n):
        start, audio = self.base * FRAME / SR, np.concatenate(self.buf[:n])
        self._drop(n)
        return start, audio
