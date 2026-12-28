"""Control tests with a fake microphone. Run: .venv/bin/python -m unittest -v"""

import os
import shutil
import tempfile
import threading
import time
import unittest
from pathlib import Path

import numpy as np

import engine


class FakeStream:
    def __init__(self, owner, samplerate, callback, **_):
        self.owner, self.rate, self.callback = owner, samplerate, callback
        self.active = False

    def start(self):
        self.active = True
        self.owner.open += 1
        threading.Thread(target=self._feed, daemon=True).start()

    def _feed(self):
        block = np.full((self.rate // 20, 1), 0.1, np.float32)
        while self.active:
            self.callback(block, len(block), None, None)
            time.sleep(0.05)

    def stop(self):
        self.active = False

    def close(self):
        self.owner.open -= 1


class FakeSD:
    def __init__(self, fail=False):
        self.open, self.fail = 0, fail

    def query_devices(self, kind):
        return {"default_samplerate": 16000.0}

    def InputStream(self, **kwargs):
        if self.fail:
            raise OSError("denied")
        return FakeStream(self, **kwargs)


class EngineTest(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.dir, True)
        self.sd = FakeSD()
        self.gate = threading.Event()
        self.gate.set()
        self.calls = 0

    def factory(self):
        def transcribe(audio, rate):
            self.gate.wait()
            self.calls += 1
            return f"segment{self.calls}"

        return transcribe

    def start(self, factory=None):
        thread = threading.Thread(
            target=engine.run,
            args=(self.dir, self.sd, factory or self.factory),
            daemon=True,
        )
        thread.start()
        self.addCleanup(self.stop, thread)
        return thread

    def stop(self, thread):
        self.gate.set()
        if self.dir.is_dir():
            self.control("quit")
        thread.join(2)

    def control(self, value):
        (self.dir / "control").write_text(value)

    def status(self):
        lines = (self.dir / "status").read_text().split("\n", 3)
        return dict(zip(("state", "seconds", "bars", "body"), lines))

    def wait(self, predicate, timeout=3):
        end = time.time() + timeout
        while time.time() < end:
            try:
                if predicate(self.status()):
                    return self.status()
            except FileNotFoundError:
                pass
            time.sleep(0.02)
        self.fail("timed out")

    def test_record_pause_append_quit(self):
        thread = self.start()  # no control file: defaults to record
        status = self.wait(lambda s: s["state"] == "recording" and int(s["seconds"]) >= 1)
        self.assertTrue(status["bars"].isdigit())
        self.assertLessEqual(len(status["bars"]), 80)
        self.assertEqual((self.dir / "status").stat().st_mode & 0o777, 0o600)
        self.control("pause")
        self.wait(lambda s: s["state"] == "paused" and s["body"] == "segment1")
        self.assertEqual(self.sd.open, 0)
        self.control("record")
        self.wait(lambda s: s["state"] == "recording")
        time.sleep(0.5)
        self.control("pause")
        self.wait(lambda s: s["body"] == "segment1 segment2")
        self.control("quit")
        thread.join(2)
        self.assertFalse(thread.is_alive())
        self.assertEqual({p.name for p in self.dir.iterdir()}, {"control", "status"})

    def test_transcribing_keeps_heartbeat_and_quit_is_prompt(self):
        self.gate.clear()
        thread = self.start()
        time.sleep(0.5)
        self.control("pause")
        self.wait(lambda s: s["state"] == "transcribing")
        self.assertEqual(self.sd.open, 0)
        old = time.time() - 11
        os.utime(self.dir / "control", (old, old))
        thread.join(2)
        self.assertFalse(thread.is_alive())

    def test_clear_discards_history_and_in_flight_result(self):
        self.start()
        self.wait(lambda s: len(s["bars"]) >= 10)
        self.control("pause")
        self.wait(lambda s: s["body"] == "segment1")
        self.gate.clear()
        self.control("record")
        self.wait(lambda s: s["state"] == "recording")
        time.sleep(0.5)
        self.control("pause")
        self.wait(lambda s: s["state"] == "transcribing")
        (self.dir / "clear").touch()
        self.wait(lambda s: s["state"] == "paused" and not s["body"])
        self.gate.set()
        self.control("record")
        self.wait(lambda s: s["state"] == "recording")
        time.sleep(0.5)
        self.control("pause")
        self.wait(lambda s: s["body"] == "segment3")

    def test_loading(self):
        def slow():
            self.gate.wait()
            return self.factory()

        self.gate.clear()
        self.start(slow)
        time.sleep(0.5)
        self.control("pause")
        self.wait(lambda s: s["state"] == "loading")
        self.gate.set()
        self.wait(lambda s: s["state"] == "paused" and s["body"] == "segment1")

    def test_stale_heartbeat_releases_mic(self):
        self.control("record")
        old = time.time() - 9
        os.utime(self.dir / "control", (old, old))
        thread = self.start()
        thread.join(3)
        self.assertFalse(thread.is_alive())
        self.assertEqual(self.sd.open, 0)

    def test_directory_removed(self):
        thread = self.start()
        self.wait(lambda s: s["state"] == "recording")
        shutil.rmtree(self.dir)
        thread.join(2)
        self.assertFalse(thread.is_alive())
        self.assertEqual(self.sd.open, 0)

    def test_initial_pause_never_opens_mic(self):
        self.control("pause")
        self.sd.fail = True
        self.start()
        self.wait(lambda s: s["state"] == "paused" and s["seconds"] == "0")

    def test_mic_error(self):
        self.sd.fail = True
        self.start()
        self.wait(lambda s: s["state"] == "error" and "denied" in s["body"])

    def test_model_error_releases_mic(self):
        def broken():
            raise RuntimeError("no model")

        self.start(broken)
        self.wait(lambda s: s["state"] == "error" and "no model" in s["body"])
        self.assertEqual(self.sd.open, 0)


if __name__ == "__main__":
    unittest.main()
