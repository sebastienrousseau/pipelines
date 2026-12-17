#!/usr/bin/env bash
# Run docs.yml's "Unpack the site and add the host files" step on a
# fixture site, as the Cloudflare deploy job does, and print the
# directory it writes. Usage: tests/host-files.sh DOCS_YML TYPE SITE_DIR
# (INLINE_STYLES=true for the inline-styles input).
set -euo pipefail
docs=$1 type=$2 fixture=$3
tmp=$(mktemp -d)
mkdir -p "$tmp/artifact"
tar -cf "$tmp/artifact/artifact.tar" -C "$fixture" .
python3 - "$docs" > "$tmp/step.sh" <<'PY'
import sys
lines = open(sys.argv[1], encoding="utf-8").read().split("\n")
start = lines.index("      - name: Unpack the site and add the host files")
assert lines[start + 1] == "        run: |"
body = []
for line in lines[start + 2:]:
    if line.startswith("      - ") or (line and not line.startswith("          ")):
        break
    body.append(line[10:])
print("\n".join(body))
PY
RUNNER_TEMP=$tmp TYPE=$type DOMAIN=docs.example.com CRATE= INLINE_STYLES=${INLINE_STYLES:-false} bash "$tmp/step.sh" >&2
echo "$tmp/site"
