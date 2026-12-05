"""Llig la configuració del projecte."""
# ruff: file-ignore[print]

import sys
import tomllib
from pathlib import Path

try:
    config = tomllib.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))

    project = config["project"]
    app = config["tool"]["app"]

    values = {
        "PROJECT_ID": project["name"],
        "APP_TITLE": app["title"],
        "PYTHON_VERSION": app["python-version"],
    }

except (OSError, IndexError, KeyError, TypeError, tomllib.TOMLDecodeError) as exc:
    raise SystemExit(1) from exc

for key, value in values.items():
    if not isinstance(value, str) or "\n" in value or "\r" in value:
        raise SystemExit(1)

    print(f"{key}={value}")
