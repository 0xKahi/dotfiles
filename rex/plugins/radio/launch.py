"""Start an isolated worker outside the short-lived Rex callback."""

import os
import subprocess
import sys
import tempfile
from pathlib import Path

with tempfile.TemporaryDirectory(prefix="rex-radio-", delete=False) as directory:
    root = Path(directory)
    try:
        (root / "control").write_text(sys.argv[1])
        process = subprocess.Popen(
            [sys.executable, str(Path(__file__).with_name("engine.py")), directory, "--private"],
            env={**os.environ, "REX_RADIO_LANGUAGE": sys.argv[2] if len(sys.argv) > 2 else "auto"},
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except Exception:
        (root / "control").unlink(missing_ok=True)
        root.rmdir()
        raise
    print(directory)
