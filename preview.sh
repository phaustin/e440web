#!/bin/bash
# Serve the BASE_URL=/e440 build locally at http://localhost:PORT/e440/
# this works by linking _build/html under a /e440 folder so the
# path becomes http://localhost:8000/e440/
# Usage: ./preview.sh [port]   (default 8000; run ./doit.sh first)
set -euo pipefail

port="${1:-8000}"
here="$(cd "$(dirname "$0")" && pwd)"
build="$here/_build/html"
#
# this will produce //e440serve on macos, but
# that works
#
serve="${TMPDIR:-/tmp}/e440serve"
echo "serving from folder $serve"

if [ ! -f "$build/index.html" ]; then
    echo "No build found at $build. Run ./doit.sh first." >&2
    exit 1
fi

mkdir -p "$serve"
ln -sfn "$build" "$serve/e440"

echo "Serving $build at http://localhost:$port/e440/  (Ctrl-C to stop)"
cd "$serve"
exec python3 -m http.server "$port"
