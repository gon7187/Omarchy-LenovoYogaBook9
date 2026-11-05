#!/usr/bin/env python3
"""Keep the existing test entry point; isolate installer writes in the shell test."""

import subprocess
from pathlib import Path

subprocess.run(
    ["bash", str(Path(__file__).with_suffix(".sh"))],
    check=True,
)
