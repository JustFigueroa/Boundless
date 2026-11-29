#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if ! command -v python3 >/dev/null 2>&1; then
  echo "Python 3 is needed to serve the included compiled web app."
  exit 1
fi
if [[ ! -f preview/index.html ]]; then
  echo "Build a preview first: flutter build web --release"
  exit 1
fi
exec python3 tool/serve_preview.py
