#!/usr/bin/env bash
# Callers pin a pipelines reusable workflow by a full commit SHA with a
# version comment (decision D4):
#
#   uses: sebastienrousseau/pipelines/.github/workflows/<file>.yml@<40 hex> # v<version>
#
# A branch or a tag can move under a caller; a commit cannot, and
# Dependabot moves the SHA and the comment together. This lists every
# line in the README, docs/, examples/ and the workflows' usage comments
# (or in the paths given) that names a workflow of this repository with
# any other ref, and exits 1 when there is one.
#
# Usage: scripts/check-pins.sh [path...]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -eq 0 ]; then
  set -- "$root/README.md" "$root/docs" "$root/examples" "$root/.github/workflows"
fi
for path in "$@"; do
  [ -e "$path" ] || { echo "No such path: $path" >&2; exit 2; }
done

ref='pipelines/\.github/workflows/[A-Za-z0-9_.-]+\.ya?ml@'
pinned="${ref}[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+"

offenders="$(grep -rHnE --include='*.md' --include='*.yml' --include='*.yaml' "$ref" "$@" |
  grep -vE "$pinned" || true)"

if [ -n "$offenders" ]; then
  echo "Pin each reusable workflow by a full commit SHA with a version comment:"
  echo "$offenders"
  exit 1
fi
echo "Every reusable workflow reference is pinned by a full SHA."
