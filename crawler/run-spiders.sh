#!/usr/bin/env bash
# Run all autoscout24-trends spiders.
#
# Installs/updates the project via uv (https://github.com/astral-sh/uv) from
# pyproject.toml and uv.lock, then delegates to run-spiders.py.  Designed to
# be called directly by a systemd timer or a cron job so that a plain `git pull`
# is enough to pick up new package versions on the next scheduled run.  Requires
# uv (https://docs.astral.sh/uv/getting-started/installation/), Python 3.14 and
# Node.js (for pminit/pythonmonkey) on the caller's PATH: uv never downloads its
# own Python.  `make install-service` gives the crawler unit the PATH of the
# shell that ran it.
#
# Logs are written to $XDG_STATE_HOME/autoscout24-trends/ (default
# ~/.local/state/autoscout24-trends/) with daily rotation managed by
# Python's TimedRotatingFileHandler.  Shell-level output redirection
# (>> ... 2>&1) is no longer needed for normal operation.

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# The shims of version managers such as pyenv or mise read .python-version from
# the working directory, and cron starts in $HOME.
cd "$SCRIPT_DIR"

echo "Installing/updating dependencies"
uv sync --project "$SCRIPT_DIR" --no-managed-python

echo "Starting spiders"
"$SCRIPT_DIR/.venv/bin/python" "$SCRIPT_DIR/run-spiders.py" "$@"
