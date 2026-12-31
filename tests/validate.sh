#!/usr/bin/env bash
# Comprehensive validation suite for the pipelines repository.
# This is the "unit test" for a workflow-only repo.
# Run: bash tests/validate.sh
set -euo pipefail

PASS=0
FAIL=0
WORKFLOWS=".github/workflows"

pass() { PASS=$((PASS + 1)); echo "  PASS: $1"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
check() { if eval "$2" >/dev/null 2>&1; then pass "$1"; else fail "$1"; fi; }

echo "=== 1. YAML Validation ==="
check "yamllint workflows" "yamllint -d '{extends: default, rules: {line-length: {max: 200}, truthy: disable, comments-indentation: disable, document-start: disable}}' $WORKFLOWS/ templates/"
check "yamllint examples" "yamllint -d '{extends: default, rules: {line-length: {max: 200}, truthy: disable, comments-indentation: disable, document-start: disable}}' examples/"

echo ""
echo "=== 2. actionlint ==="
check "actionlint passes" "command -v actionlint >/dev/null && actionlint || \"$(go env GOPATH 2>/dev/null)/bin/actionlint\""

echo ""
echo "=== 3. Supply Chain: SHA Pinning ==="
# Only `uses:` lines: an action tag can move, but a `go install ...@vX.Y.Z`
# names an immutable Go module version (sum.golang.org pins it).
check "no mutable @v tags in workflows" "! grep -rE 'uses:[^#]*@v[0-9]' $WORKFLOWS/"
check "no @master tags (except comments)" "! grep -P 'uses:.*@master(?!\s)' $WORKFLOWS/"

echo ""
echo "=== 4. Permissions Lockdown ==="
for f in "$WORKFLOWS"/*.yml; do
  name=$(basename "$f")
  check "permissions: {} in $name" "grep -q '^permissions: {}' '$f'"
done

echo ""
echo "=== 5. Job-Level Permissions ==="
for f in "$WORKFLOWS"/*.yml; do
  name=$(basename "$f")
  # Every workflow_call workflow should have job-level permissions
  if grep -q 'workflow_call' "$f"; then
    check "job permissions in $name" "grep -q '    permissions:' '$f'"
  fi
done

echo ""
echo "=== 6. Timeouts ==="
for f in "$WORKFLOWS"/*.yml; do
  name=$(basename "$f")
  if grep -q 'runs-on:' "$f"; then
    check "timeout-minutes in $name" "grep -q 'timeout-minutes' '$f'"
  fi
done

echo ""
echo "=== 7. Shallow Clones ==="
for f in "$WORKFLOWS"/*.yml; do
  name=$(basename "$f")
  if grep -q 'actions/checkout' "$f"; then
    check "persist-credentials: false in $name" "grep -q 'persist-credentials: false' '$f'"
  fi
done

echo ""
echo "=== 8. Required Files ==="
check "SECURITY.md exists" "test -f SECURITY.md"
check "CHANGELOG.md exists" "test -f CHANGELOG.md"
check "CONTRIBUTING.md exists" "test -f CONTRIBUTING.md"
check "CODE_OF_CONDUCT.md exists" "test -f CODE_OF_CONDUCT.md"
check "README.md exists" "test -f README.md"
check "LICENSE-MIT exists" "test -f LICENSE-MIT"
check "LICENSE-APACHE holds the full licence text" "grep -q 'END OF TERMS AND CONDITIONS' LICENSE-APACHE"

echo ""
echo "=== 9. Workflow Coverage ==="
check "rust-ci.yml exists" "test -f $WORKFLOWS/rust-ci.yml"
check "python-ci.yml exists" "test -f $WORKFLOWS/python-ci.yml"
check "node-ci.yml exists" "test -f $WORKFLOWS/node-ci.yml"
check "go-ci.yml exists" "test -f $WORKFLOWS/go-ci.yml"
check "release.yml exists" "test -f $WORKFLOWS/release.yml"
check "security.yml exists" "test -f $WORKFLOWS/security.yml"
check "docker.yml exists" "test -f $WORKFLOWS/docker.yml"
check "docs.yml exists" "test -f $WORKFLOWS/docs.yml"
check "labeler.yml exists" "test -f $WORKFLOWS/labeler.yml"
check "stale.yml exists" "test -f $WORKFLOWS/stale.yml"
check "validate.yml exists" "test -f $WORKFLOWS/validate.yml"
check "scorecard.yml exists" "test -f $WORKFLOWS/scorecard.yml"
check "codeql.yml exists" "test -f $WORKFLOWS/codeql.yml"

echo ""
echo "=== 10. Supply Chain Features ==="
check "attest-build-provenance in release.yml" "grep -q 'attest-build-provenance' $WORKFLOWS/release.yml"
check "cosign in docker.yml" "grep -q 'cosign' $WORKFLOWS/docker.yml"
check "pypi-publish in release.yml" "grep -q 'pypi-publish' $WORKFLOWS/release.yml"
check "--provenance in release.yml" "grep -q '\-\-provenance' $WORKFLOWS/release.yml"
check "sbom-action in release.yml" "grep -q 'sbom-action' $WORKFLOWS/release.yml"
check "sbom-action in docker.yml" "grep -q 'sbom-action' $WORKFLOWS/docker.yml"
check "scorecard-action in scorecard.yml" "grep -q 'scorecard-action' $WORKFLOWS/scorecard.yml"

echo ""
echo "=== 11. ARM64 Runner Support ==="
for f in rust-ci.yml python-ci.yml node-ci.yml go-ci.yml security.yml; do
  check "runner input in $f" "grep -q 'runner:' $WORKFLOWS/$f"
done

echo ""
echo "=== 12. Examples ==="
check "examples/ has 5+ files" "test \$(ls examples/*.yml 2>/dev/null | wc -l) -ge 5"

echo ""
echo "=== 13. Templates ==="
check "dependabot.yml has gomod" "grep -q 'gomod' templates/dependabot.yml"
check "labeler.yml has go patterns" "grep -q '\\*\\*/\\*.go' templates/labeler.yml"

echo ""
echo "=== 14. Toolchain Override ==="
# A caller's rust-toolchain.toml beats `rustup default`, so every job that
# installs inputs.rust-version must export RUSTUP_TOOLCHAIN and verify it.
for f in rust-ci.yml docs.yml; do
  check "every rust-version install is pinned and verified in $f" \
    "[ \$(grep -c 'toolchain: \${{ inputs.rust-version }}' $WORKFLOWS/$f) -eq \$(grep -c 'name: Verify the toolchain in use' $WORKFLOWS/$f) ] && [ \$(grep -c 'RUSTUP_TOOLCHAIN=' $WORKFLOWS/$f) -ge 1 ]"
done

echo ""
echo "=== 15. Hash-Pinned pip Installs ==="
# Scorecard counts a pip install as pinned only with --require-hashes, or
# for a local editable install with --no-deps. The tools come from the
# locks in requirements/, which the reusable workflows fetch at their own
# commit, so every lock a workflow names must exist.
unhashed_pip_installs() {
  grep -rnE 'pip3? install( |$)' "$WORKFLOWS"/ | grep -vE -- '--require-hashes|--no-deps -e \.( |$)'
}
missing_locks() {
  local f
  for f in $(sed -n 's/^ *FILES: //p' "$WORKFLOWS"/*.yml | tr ' ' '\n' | sort -u); do
    [ -f "requirements/$f.txt" ] || echo "requirements/$f.txt"
  done
}
locked_default() {
  local tool=$1 locked
  locked=$(sed -n "s/^$tool==\([^ ;]*\).*/\1/p" "requirements/$tool.txt")
  [ -n "$locked" ] && grep -A8 "^      $tool-version:" "$WORKFLOWS/python-ci.yml" | grep -q "default: '$locked'"
}
check "every pip install requires hashes" "[ -z \"\$(unhashed_pip_installs)\" ]"
check "every fetched lock exists in requirements/" "[ -z \"\$(missing_locks)\" ]"
for tool in ruff mypy; do
  check "$tool-version default matches requirements/$tool.txt" "locked_default $tool"
done
# The Python that docs.yml sets up for JOB when a caller names none must be
# at least the one its lock was resolved for (`--python-version` in the
# lock's header). sphinx.txt once held only Sphinx 9.2.0, which needs 3.13,
# while the job ran on 3.12, so pip found nothing to install.
default_python_fits_lock() {
  local job=$1 lock=$2 default resolved
  default=$(awk -v job="  $job:" '$0==job{f=1} f&&/python-version: /{print; exit}' "$WORKFLOWS/docs.yml" \
    | sed -n "s/.*|| '\([0-9.]*\)'.*/\1/p")
  resolved=$(sed -n '2s/.*--python-version \([0-9.]*\) .*/\1/p' "requirements/$lock.txt")
  [ -n "$default" ] && [ -n "$resolved" ] \
    && [ "$(printf '%s\n' "$resolved" "$default" | sort -V | head -1)" = "$resolved" ]
}
check "docs.yml builds MkDocs with a Python its lock supports" "default_python_fits_lock build-mkdocs mkdocs"
check "docs.yml builds Sphinx with a Python its lock supports" "default_python_fits_lock build-sphinx sphinx"
# uv drops back to releases from years ago when the newest one does not
# support the oldest Python, and says nothing.
check "the Sphinx lock holds one release of Sphinx" "[ \"\$(grep -c '^sphinx==' requirements/sphinx.txt)\" = 1 ]"

echo ""
echo "=== 16. Rust Coverage Engine ==="
RUST_CI="$WORKFLOWS/rust-ci.yml"
# ptrace reports lines that ran as missed, so it is there for callers that
# ask for it, never the default.
check "rust-ci.yml declares coverage-engine with default llvm" \
  "awk '/^      coverage-engine:/{f=1} f&&/default:/{print; exit}' '$RUST_CI' | grep -q \"'llvm'\""
check "rust-ci.yml passes the engine to tarpaulin" \
  "grep -qF -- '--engine \"\$ENGINE\"' '$RUST_CI'"
check "rust-ci.yml rejects engines other than ptrace and llvm" \
  "grep -qF 'ptrace | llvm) ;;' '$RUST_CI'"
# The coverage step's script must take inputs from env, never `${{ }}`.
coverage_script_has_expressions() {
  awk '/name: Generate coverage/{f=1} f&&/run: \|/{r=1; next} f&&r&&/^      - /{exit} f&&r' "$RUST_CI" | grep -q '[$]{{'
}
check "rust-ci.yml coverage script expands no inputs" "! coverage_script_has_expressions"

echo ""
echo "=== 17. Release apt Sources ==="
RELEASE="$WORKFLOWS/release.yml"
# A third-party apt source on the runner image (Google Chrome) serving a
# bad index failed `apt-get update`, and with it an ssg release. The
# cross-toolchain step drops those sources and runs every update through
# apt_update, which tolerates a residual failure; apt-get install still
# fails if the package is unavailable.
check "release.yml drops the Google Chrome and Microsoft apt sources" \
  "grep -qF '/etc/apt/sources.list.d/google-chrome.list' '$RELEASE' && grep -qF '/etc/apt/sources.list.d/microsoft-prod.list' '$RELEASE'"
check "release.yml runs apt-get update only through apt_update" \
  "[ \"\$(grep -c 'sudo apt-get update' '$RELEASE')\" -eq 1 ] && grep -A1 'sudo apt-get update' '$RELEASE' | grep -qF '|| echo'"

echo ""
echo "=== 18. Docs on Cloudflare ==="
DOCS="$WORKFLOWS/docs.yml"
# GitHub Pages stays the default, so existing callers are unchanged.
check "docs.yml host input defaults to pages" \
  "awk '/^      host:/{f=1} f&&/default:/{print; exit}' '$DOCS' | grep -q \"'pages'\""
check "docs.yml Pages deploy runs only for host pages" "grep -qF \"inputs.host == 'pages'\" '$DOCS'"
check "docs.yml Cloudflare deploy runs only for host cloudflare" "grep -qF \"inputs.host == 'cloudflare'\" '$DOCS'"
check "docs.yml Cloudflare deploy never runs on pull requests" "grep -qF \"github.event_name != 'pull_request'\" '$DOCS'"
check "docs.yml declares the Cloudflare secrets as optional" \
  "grep -A2 '^      CLOUDFLARE_API_TOKEN:' '$DOCS' | grep -q 'required: false'"
# Inputs reach shell scripts through env, never through \${{ }} in run:.
docs_run_scripts_expand_inputs() {
  awk '/run: \|/{r=1; next} r&&/^      - |^  [a-z-]+:$/{r=0} r' "$DOCS" | grep -q '[$]{{ *inputs\.'
}
check "docs.yml run scripts expand no inputs" "! docs_run_scripts_expand_inputs"
check "docs.yml post-build reaches the shell through env" "grep -qF 'POST_BUILD: \${{ inputs.post-build }}' '$DOCS' && grep -qF 'bash -euo pipefail -c \"\$POST_BUILD\"' '$DOCS'"
check "docs.yml turns rustdoc redirect stubs into 301s" "grep -qF 'rustdoc redirect stubs:' '$DOCS'"
check "docs.yml puts the stub 301s before the dynamic rules" "grep -qF 'lines[:first] + rules + lines[first:]' '$DOCS'"
check "docs.yml refuses a CSP line over 2,000 characters" "grep -qF 'Cloudflare allows 2,000 per _headers line' '$DOCS'"

echo ""
echo "=== 19. Callers Pin by Full SHA ==="
# Decision D4: the README, docs/ and examples/ show every reusable
# workflow pinned by a 40-hex commit with a version comment, never @main.
PINS="tests/fixtures/pins"
check "README, docs and examples pin pipelines by full SHA" "bash scripts/check-pins.sh"
check "check-pins.sh accepts a SHA with a version comment" "bash scripts/check-pins.sh $PINS/pinned.yml"
for f in branch tag short-sha no-comment; do
  check "check-pins.sh rejects the $f form" "! bash scripts/check-pins.sh $PINS/$f.yml"
done

echo ""
echo "=== 20. Caller Guide ==="
# docs/CALLERS.md's reference tables are generated from the workflows'
# inputs, secrets, outputs and job permissions, never written by hand.
check "docs/CALLERS.md reference matches the workflows" "python3 scripts/workflow-docs.py --check docs/CALLERS.md"

echo ""
echo "=== 21. Signed Release Assets ==="
# This repository's own releases carry SHA256SUMS, its Sigstore bundle
# and the build provenance, which OpenSSF Scorecard's Signed-Releases
# check looks for (*.sigstore.json, *.intoto.jsonl).
ASSETS="$WORKFLOWS/release-assets.yml"
check "release-assets.yml runs on release tags" "grep -qF \"tags: ['v*']\" '$ASSETS'"
check "release-assets.yml attests build provenance" "grep -qF 'actions/attest-build-provenance@' '$ASSETS' && grep -qF '.intoto.jsonl' '$ASSETS'"
check "release-assets.yml signs SHA256SUMS with Sigstore" "grep -qF 'cosign sign-blob --yes --bundle release/SHA256SUMS.sigstore.json release/SHA256SUMS' '$ASSETS'"
check "release-assets.yml titles a new release <project> <version>" "grep -qF -- '--title \"pipelines \${TAG#v}\"' '$ASSETS'"
check "release-assets.yml sums every attached file into the notes" \
  "grep -A3 -F \"echo '\\\`\\\`\\\`text'\" '$ASSETS' | grep -qF '(cd release && sha256sum -- * | sort -k2)'"

echo ""
echo "=== 22. Static Docs Build Command ==="
# type: static can build the site in CI before the upload. The command is
# the caller's text: it reaches the shell through env, runs with the
# job's read-only token and no secrets, and is off unless set.
static_job() { awk '/^  build-static:/{f=1} f&&/^  [a-z-]+:$/&&!/build-static/{exit} f' "$DOCS"; }
check "docs.yml build-command input defaults to empty" \
  "awk '/^      build-command:/{f=1} f&&/default:/{print; exit}' '$DOCS' | grep -q \"''\""
check "docs.yml static build runs only when build-command is set" "static_job | grep -qF \"if: inputs.build-command != ''\""
check "docs.yml build-command reaches the shell through env" \
  "static_job | grep -qF 'BUILD_COMMAND: \${{ inputs.build-command }}' && static_job | grep -qF 'bash -euo pipefail -c \"\$BUILD_COMMAND\"'"
check "docs.yml static build runs from working-directory" "static_job | grep -qF 'working-directory: \${{ inputs.working-directory }}'"
check "docs.yml static build job reads only" "static_job | grep -A1 '^    permissions:' | grep -q 'contents: read' && ! static_job | grep -q 'write'"
check "docs.yml static build passes no secrets" "! static_job | grep -q 'secrets\.[A-Z]'"
check "docs.yml setup-uv input defaults to false" \
  "awk '/^      setup-uv:/{f=1} f&&/default:/{print; exit}' '$DOCS' | grep -q 'false'"
check "docs.yml static build sets up Python and uv only when asked" \
  "static_job | grep -B1 -A1 'actions/setup-python@' | grep -qF 'if: inputs.setup-uv' && static_job | grep -B1 -A1 'astral-sh/setup-uv@' | grep -qF 'if: inputs.setup-uv'"

echo ""
echo "=== 23. Site Headers for Every Docs Type ==="
# The Cloudflare deploy writes _headers with a Content-Security-Policy
# for every site type, built from the site's own inline code. The step
# runs here on fixture sites, as the deploy job runs it.
sha() { printf '%s' "$1" | openssl dgst -sha256 -binary | base64; }
STATIC_SITE=$(bash tests/host-files.sh "$DOCS" static tests/fixtures/sites/static 2>/dev/null)
RUST_SITE=$(bash tests/host-files.sh "$DOCS" rust tests/fixtures/sites/rust 2>/dev/null)
static_csp() { grep -F 'Content-Security-Policy:' "$STATIC_SITE/_headers"; }
rust_csp() { grep -F 'Content-Security-Policy:' "$RUST_SITE/_headers"; }
check "docs.yml writes a CSP for a static site" "static_csp"
check "docs.yml writes a CSP for a rustdoc site" "rust_csp"
SCRIPT_HERE=$(sha '__md_scope=new URL(".",location)')
SCRIPT_UP=$(sha '__md_scope=new URL("..",location)')
check "static CSP allows each inline script by hash" \
  "static_csp | grep -qF \"'sha256-$SCRIPT_HERE'\" && static_csp | grep -qF \"'sha256-$SCRIPT_UP'\""
check "static CSP allows the <style> block by hash" "static_csp | grep -qF \"style-src 'self' 'sha256-$(sha ':root{--accent:#0a7}')'\""
check "static CSP hashes no JSON data block" "! static_csp | grep -qF \"$(sha '{\"base\":\".\"}')\""
check "static CSP has no 'unsafe-hashes' without inline handlers" "! static_csp | grep -qF 'unsafe-hashes'"
check "rustdoc CSP allows its inline handler by hash" \
  "rust_csp | grep -qF \"'unsafe-hashes'\" && rust_csp | grep -qF \"'sha256-$(sha 'history.back()')'\""
check "CSP allows style attributes only where pages have them" "static_csp | grep -qF \"style-src-attr 'unsafe-inline'\""
INLINE_SITE=$(INLINE_STYLES=true bash tests/host-files.sh "$DOCS" static tests/fixtures/sites/static 2>/dev/null)
inline_csp() { grep -F 'Content-Security-Policy:' "$INLINE_SITE/_headers"; }
check "docs.yml inline-styles input defaults to false" \
  "awk '/^      inline-styles:/{f=1} f&&/default:/{print; exit}' '$DOCS' | grep -q 'false'"
check "inline-styles allows inline styles, with no style hash to cancel it" \
  "inline_csp | grep -qF \"style-src 'self' 'unsafe-inline';\""
check "inline-styles leaves scripts hash-only" \
  "inline_csp | grep -qF \"'sha256-$SCRIPT_HERE'\" && ! inline_csp | grep -qE \"script-src[^;]*unsafe-inline\""
check "only a rustdoc site caches /static.files/" \
  "grep -qF '/static.files/*' '$RUST_SITE/_headers' && ! grep -qF '/static.files/*' '$STATIC_SITE/_headers'"

echo ""
echo "==============================="
echo "Results: $PASS passed, $FAIL failed"
echo "==============================="
[ "$FAIL" -eq 0 ] && echo "ALL TESTS PASSED" || exit 1
