"""Radio: local voice dictation engine.

Usage: .venv/bin/python engine.py DIR

DIR/control (written by the UI): record | pause | quit. Its mtime is the
heartbeat. DIR/status (written here, atomically):
    state, seconds recorded, amplitude digits, then transcript or error.

Audio stays in memory and is never written to disk.
"""

import os
import queue
import sys
import tempfile
import threading
import time
from collections import deque
from pathlib import Path

import numpy as np

MODEL = "mlx-community/cohere-transcribe-2.0-nano-8bit"
REVISION = "a672c2ff33b580749bd81473b4526a1a0b021e9f"
HEARTBEAT_TIMEOUT = 10.0
TICK = 0.05
BARS = 80
MIN_SECONDS = 0.3
SILENCE_PEAK = 0.005  # quieter segments are skipped: models hallucinate on silence


def load_transcriber():
    """Load the cached model. Must be called on the thread that transcribes."""
    os.environ.setdefault("HF_HUB_OFFLINE", "1")
    os.environ.setdefault("HF_HUB_DISABLE_TELEMETRY", "1")
    from mlx_audio.stt import load

    language = os.environ.get("REX_RADIO_LANGUAGE", "auto")
    model = load(MODEL, revision=REVISION)

    def transcribe(audio, sample_rate):
        result = model.generate(
            audio, sample_rate=sample_rate, language=language, transcript_mode="clean"
        )
        return result.text

    return transcribe


def digit(rms):
    """Map RMS amplitude to 0-9 on a -50..-10 dBFS scale."""
    db = 20 * np.log10(max(float(rms), 1e-9))
    return str(int(np.clip(round((db + 50) / 40 * 9), 0, 9)))


class Recorder:
    """One microphone session per record..pause span."""

    def __init__(self, sd):
        self.sd = sd
        self.stream = None
        self.lock = threading.Lock()
        self.bars = deque(maxlen=BARS)
        self.total_seconds = 0.0

    def start(self):
        self.rate = int(self.sd.query_devices(kind="input")["default_samplerate"])
        self.chunks = []
        self.pending = np.zeros(0, np.float32)
        self.stream = self.sd.InputStream(
            samplerate=self.rate,
            channels=1,
            dtype="float32",
            latency="high",  # tolerate stalls while the model loads
            callback=self._callback,
        )
        self.stream.start()

    def _callback(self, indata, frames, time_info, status):
        samples = indata[:, 0].copy()
        with self.lock:
            self.chunks.append(samples)
            self.total_seconds += len(samples) / self.rate
            self.pending = np.concatenate((self.pending, samples))
            step = self.rate // 20
            while len(self.pending) >= step:
                self.bars.append(digit(np.sqrt(np.mean(self.pending[:step] ** 2))))
                self.pending = self.pending[step:]

    def stop(self):
        """Release the mic and return (audio, sample_rate), or None."""
        if self.stream is None:
            return None
        stream, self.stream = self.stream, None
        try:
            stream.stop()  # drains buffered audio
        finally:
            stream.close()
        with self.lock:
            chunks, self.chunks = self.chunks, []
        return (np.concatenate(chunks), self.rate) if chunks else None

    def snapshot(self):
        with self.lock:
            return int(self.total_seconds), "".join(self.bars)


class Worker(threading.Thread):
    """Loads the model and transcribes segments in order."""

    def __init__(self, factory):
        super().__init__(daemon=True)
        self.factory = factory
        self.segments = queue.Queue()
        self.parts = []
        self.generation = 0
        self.pending = 0
        self.ready = False
        self.error = None
        self.lock = threading.Lock()

    def submit(self, audio, rate):
        if len(audio) < MIN_SECONDS * rate or np.abs(audio).max() < SILENCE_PEAK:
            return
        with self.lock:
            self.pending += 1
            self.segments.put((self.generation, audio, rate))

    def clear(self):
        # A previous inference may still be running when the user clears.
        with self.lock:
            self.generation += 1
            self.parts.clear()
            self.pending = 0

    def run(self):
        try:
            transcribe = self.factory()
            self.ready = True
            while True:
                generation, audio, rate = self.segments.get()
                if generation != self.generation:
                    continue
                text = transcribe(audio, rate).strip()
                with self.lock:
                    if generation != self.generation:
                        continue
                    if text:
                        self.parts.append(text)
                    self.pending -= 1
        except Exception as exc:
            self.error = f"Transcription failed: {type(exc).__name__}: {exc}"

    def snapshot(self):
        with self.lock:
            return self.pending, " ".join(self.parts)


def write_status(directory, text):
    fd, temp = tempfile.mkstemp(prefix=".status-", dir=directory)  # mode 0600
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(text)
        os.replace(temp, directory / "status")
    except BaseException:
        Path(temp).unlink(missing_ok=True)
        raise


def run(directory, sd=None, factory=load_transcriber):
    """Serve DIR until quit, a stale heartbeat, or DIR disappearing."""
    directory = Path(directory)
    control = directory / "control"
    heartbeat = time.time()
    command = "record"
    recorder = worker = error = None

    def read_control():
        nonlocal command, heartbeat
        try:
            heartbeat = control.stat().st_mtime
            value = control.read_text().strip()
        except FileNotFoundError:
            return
        if value in ("record", "pause", "quit"):  # ignore half-written files
            command = value

    try:
        while directory.is_dir():
            read_control()
            if command == "quit" or time.time() - heartbeat > HEARTBEAT_TIMEOUT:
                break

            if not error:
                try:
                    if recorder is None:
                        if sd is None:
                            import sounddevice as sd
                        recorder = Recorder(sd)
                    if command == "record":
                        if recorder.stream is None:
                            recorder.start()
                        elif not recorder.stream.active:
                            raise RuntimeError("input stream stopped")
                    else:
                        segment = recorder.stop()
                        if segment:
                            worker.submit(*segment)
                except Exception as exc:
                    error = f"Microphone error: {type(exc).__name__}: {exc}"

            # Started after the mic so that recording begins without delay.
            if worker is None:
                worker = Worker(factory)
                worker.start()

            error = error or worker.error
            if error and recorder and recorder.stream:
                try:
                    recorder.stop()
                except Exception:
                    pass

            clear = directory / "clear"
            clearing = clear.exists()
            if clearing:
                worker.clear()
            pending, transcript = worker.snapshot()
            seconds, bars = recorder.snapshot() if recorder else (0, "")
            if error:
                state, body = "error", error
            else:
                body = transcript
                if command == "record":
                    state = "recording"
                elif pending:
                    state = "transcribing" if worker.ready else "loading"
                else:
                    state = "paused"
            try:
                write_status(directory, f"{state}\n{seconds}\n{bars}\n{body}")
                if clearing:
                    clear.unlink(missing_ok=True)
            except FileNotFoundError:
                break
            time.sleep(TICK)
    finally:
        if recorder and recorder.stream:
            recorder.stop()


def main():
    private = sys.argv[2:] == ["--private"]
    if (len(sys.argv) != 2 and not private) or not os.path.isdir(sys.argv[1]):
        sys.exit("usage: engine.py DIR")
    os.umask(0o077)
    code = 0
    try:
        run(sys.argv[1])
    except BaseException:
        import traceback

        traceback.print_exc()
        code = 1
    # Do not wait for (or tear MLX down under) an inference still in flight.
    if private:
        directory = Path(sys.argv[1])
        for name in ("control", "status", "clear"):
            (directory / name).unlink(missing_ok=True)
        directory.rmdir()
    sys.stderr.flush()
    os._exit(code)


if __name__ == "__main__":
    main()
