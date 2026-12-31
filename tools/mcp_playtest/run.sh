#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ ! -x .venv/bin/python ]; then
    echo "Install tools/mcp_playtest/requirements.txt in tools/mcp_playtest/.venv before starting." >&2
    exit 1
fi
exec .venv/bin/python server.py
