# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.0.9] - Unreleased

### Changed

- **`rust-ci.yml` measures coverage with tarpaulin's `llvm` engine by
  default.** `ptrace`, the default until now, reports lines that ran as
  missed. Above all it does not see a program that a test starts, as
  the tests of a command line do. The same tests of sitemap-gen gave
  63.47% (205 of 323 lines) with `ptrace` and 86.32% (284 of 329) with
  `llvm`; staticweaver gave 95.15% and 95.96%. Expect a caller's number
  to move once, for a single file also downwards, and look at its
  threshold then.
  `coverage-engine: ptrace` brings the old engine back; a caller that
  already names an engine sees no change.
- **`docs.yml` builds Sphinx sites on Python 3.13** when the caller
  gives no `python-version`. MkDocs and static sites stay on 3.12.
- Tool locks move to ruff 0.17.7 (also the `ruff-version` default),
  poetry 2.5.3 and filelock 4.6.1, and the actions to codeql-action
  4.39.6, install-action 2.91.1, setup-uv 10.4.2, setup-node 7.2.0 and
  action-gh-release 3.0.6.

### Fixed

- **`docs.yml` can build a Sphinx site again.** Its lock held only
  Sphinx 9.2.0, which needs Python 3.13, while the job ran on 3.12, so
  `pip` found nothing to install. `tests/validate.sh` (section 15) now
  compares the job's Python with the one the lock was resolved for.

### Security

- docutils moves from 0.22.4 to 0.23.2, for GHSA-v94f-35v7-v735 and
  GHSA-c3cf-rq9c-2hg9, both fixed in 0.23.1. A caller that builds a
  Sphinx site on 3.11 or 3.12 must move to 3.13: no older Sphinx
  accepts the fixed docutils.

### Documentation

- The README, the caller guide, the examples and the workflows' usage
  comments pin v0.0.8 (`bc5f32f`) instead of v0.0.7.

## [0.0.8] - 2026-12-17

### Added

- **`inline-styles` input for `docs.yml`** (default `false`). It allows
  inline `<style>` elements in the site's Content-Security-Policy, for a
  theme whose scripts create them at run time: Zensical's search builds
  its stylesheet in a shadow root, so no hash taken from the pages can
  cover it. Scripts stay allowed by hash only.

### Fixed

- **Every Cloudflare docs site gets a Content-Security-Policy.** The
  `_headers` file, with the CSP, HSTS, `nosniff`, referrer and
  permissions policies, was written only for `type: rust`, so MkDocs,
  Sphinx and static sites deployed with none (standards' manual among
  them).
  The policy is built from each site's own pages: inline scripts,
  handlers and `<style>` blocks by hash, `'unsafe-hashes'` only when a
  page has inline handlers, and style attributes only when a page has
  them. A JSON data block is never run and gets no hash. Tested in
  `tests/validate.sh` (section 23), which runs the deploy step on
  fixture sites through `tests/host-files.sh`.
- **Release notes list every asset.** `release-assets.yml` wrote the
  draft's Checksums section from `SHA256SUMS`, which cannot hold its own
  hash or that of its Sigstore bundle, so v0.0.7's notes listed two of
  its four assets (corrected on the release by hand). It now sums every
  attached file. Tested in `tests/validate.sh` (section 21).

### Documentation

- The README, the caller guide, the examples and the workflows' usage
  comments pin v0.0.7 (`45443f2`) instead of v0.0.6.

## [0.0.7] - 2026-12-17

### Added

- **`docs.yml` builds a static site in CI.** A new `build-command`
  input runs from `working-directory` before the `type: static` upload,
  so a site generated in the caller's repository (a Makefile target, a
  script) is deployed without committing the output; `output-directory`
  names what it writes. The command reaches the shell through an
  environment variable, never spliced into `run:`, and runs with the
  job's read-only token and no secrets. It defaults to empty, so
  existing callers are unchanged; the static job's timeout rises from 2
  to 10 minutes to leave room for a build. Tested in `tests/validate.sh`
  (section 22); `examples/static-docs-caller.yml` shows a caller.
- **`docs.yml` sets up uv for a static build.** `setup-uv: true` installs
  Python (`python-version`) and uv, with the actions the repository
  already pins, before `build-command`, so a site built from a uv
  project (`uv run --frozen`, as the standards manual is) builds in CI.
  It defaults to false. Tested in `tests/validate.sh` (section 22).
- **Signed release assets for this repository.**
  `.github/workflows/release-assets.yml` runs on a `v*` tag: it archives
  the tagged tree, attests its build provenance, writes `SHA256SUMS`,
  signs it with Sigstore (keyless) and attaches the four files to the
  tag's release, opening a draft with the Checksums section if there is
  none yet. OpenSSF Scorecard's Signed-Releases check found no release
  assets (score -1); it looks for exactly these `.sigstore.json` and
  `.intoto.jsonl` files. It uses only actions the repository already
  pins (attest-build-provenance, cosign-installer, upload and download
  artifact). Tested in `tests/validate.sh` (section 21).
- **A caller guide, `docs/CALLERS.md`.** How to pin, which permissions
  to grant, how secrets pass, and a table of every input, secret and
  output of each reusable workflow. The tables are generated from the
  workflow files by `scripts/workflow-docs.py`, and `tests/validate.sh`
  (section 20) fails when they are stale, so they cannot drift the way
  the README's hand-written tables had (`ruff-version` still said
  `0.17.4`; `pnpm-version`, `allow-ghsas`, `output-directory` and four
  `docker.yml` inputs were missing).
- **`docs.yml` builds extra pages into Rust docs.** `post-build` runs a
  shell script after `cargo doc`, with `$SITE` (the built tree) and
  `$DOCS_URL` (its `https://` base URL), and `mdbook-version` installs
  mdBook first, so a crate can publish a user manual or SEO files beside
  its API reference. The script reaches the runner through the
  environment, never spliced into the workflow. Needed by rlg and
  noyalib, whose manuals had kept them on their own Pages workflows.
- **`docs.yml` takes the packages to document.** `cargo-doc-packages`
  (default `--workspace`, as before) lets a workspace leave out an
  internal crate, such as rlg's `xtask` or noyalib's unpublished
  benchmark crate.
- **`make check` runs every check CI runs.** A `Makefile` gives the
  repository one gate (`tests/validate.sh`: yamllint, actionlint and
  the structural tests), and `make docs` regenerates the caller guide's
  tables.

- **`docs.yml` can deploy to Cloudflare Workers.** `host: cloudflare`
  with `domain:` (and `secrets: inherit`) deploys the built docs as
  Workers static assets instead of GitHub Pages: production on the
  domain from the default branch, a workers.dev preview from any other
  pushed branch, never from a pull request. Rust docs get real 301s
  (`/` and `/<crate>` to the crate's `index.html`, each directory URL
  to its `index.html`) in place of the meta-refresh index, security
  headers with a Content Security Policy that allows rustdoc's inline
  scripts and handlers by hash (so the browser console stays clean),
  and a `noindex` 404 page served with status 404. `host` defaults to
  `pages`, so existing callers are unchanged. Tested in
  `tests/validate.sh` (section 18).

### Changed

- **The README follows the portfolio template.** Install, Requirements,
  Quick Start, the ecosystem table, Configuration, Examples, When not to
  use, Development, Security, Documentation and Stability guarantees, in
  the template's order, with the logo from cloudcdn.pro. The input
  tables moved to `docs/CALLERS.md`, where they are generated. Claims
  the repository could not back (runner pricing, compile-time savings,
  assertion counts) are gone. `docs/POLICIES.md` states the versioning,
  the caller contract and the toolchain floor, and `CODE_OF_CONDUCT.md`
  is new, worded as in sebastienrousseau/standards.
- **Callers pin pipelines by full commit SHA, never `@main`.** The
  README, `examples/` and the usage comments in `docker.yml`,
  `labeler.yml`, `node-ci.yml` and `stale.yml` now show
  `uses: sebastienrousseau/pipelines/.github/workflows/<file>.yml@<sha> # v0.0.6`,
  the commit of the latest release, which Dependabot moves with its
  comment. `scripts/check-pins.sh`, run by `tests/validate.sh`
  (section 19), fails on a branch, a tag, a short SHA or a SHA without
  its version comment; on the previous README and examples it listed 27
  references at `@main`.

### Fixed

- **`LICENSE-APACHE` holds the Apache License 2.0 itself.** It held only
  the short notice that applies the licence, not its terms. It now
  carries the terms verbatim from apache.org, followed by that notice.
  The licensing, Apache-2.0 or MIT, is unchanged, and so is the root
  `LICENSE` pointer that bestpractices.dev's `license_location` check
  reads.
- **`docs.yml` serves rustdoc's redirect stubs as 301s on Cloudflare.**
  rustdoc writes a stub page for every re-export and macro alias, each
  with its own inline `location.replace()`, and every one added a hash
  to the Content Security Policy. kyberlib's 48 hashes made the
  `_headers` line longer than Cloudflare's 2,000 characters, and the
  deploy failed after uploading (API code 100324). Each stub is now a
  `_redirects` rule (a browser keeps the `#fragment` across a 301) and
  its page is dropped, within the 2,000 static rules Workers allow; on
  kyberlib's docs 27 stubs leave 6 hashes and a 627-character line. A
  policy still over the limit now fails before the upload, with the
  hash count.
- **`docs.yml` writes rustdoc's stub 301s before the dynamic rules.**
  Cloudflare counts every `_redirects` rule after the first splat or
  placeholder as dynamic, and allows 100. The stubs went after
  `/*/ /:splat/index.html`, so noyalib's 125 stubs failed its deploy
  (API code 100324 on line 104); kyberlib's 48 had fit. They now go in
  before the first dynamic rule: on noyalib's docs, 127 static rules
  and 1 dynamic.

- **`docs.yml` redirects to the right directory for a crate name with a
  hyphen.** rustdoc writes crate `foo-bar` to `foo_bar/`, but
  `redirect-crate: foo-bar` sent `/` (GitHub Pages meta refresh and the
  Cloudflare 301) and the 404 page's home link to `/foo-bar/`, which does
  not exist; `/foo_bar` without a slash had no redirect either. Both
  now go to `/foo_bar/index.html`, and `/foo-bar` and `/foo-bar/*`
  301 there too. Seen on the frontmatter-gen preview; affects
  frontmatter-gen, html-generator, http-handle, mdx-gen, sitemap-gen
  and any other hyphenated crate.
- **Tool locks move to ruff 0.17.6, poetry 2.5.2, poetry-plugin-export
  1.10.2, filelock 4.3.1 and mkdocs-material 9.8.2, and the
  `ruff-version` default follows to `0.17.6`.** Dependabot's PR #41
  bumped the lock but could not move the default, so the "default
  matches requirements/ruff.txt" check failed; its recompile also
  dropped `--universal` markers (`colorama ; sys_platform == 'win32'`
  left `pip-audit.txt`). The locks are rebuilt with each header's
  `uv pip compile --universal` command, `--exclude-newer 2026-11-26`.

- **`docs.yml` no longer expands inputs inside a shell script.** The
  Rust build step wrote `redirect-crate` and `cname` into its script
  through `${{ }}` (zizmor template-injection, 4 high findings); they
  now reach it through `env`.

### Security

- **The Poetry and pip-audit locks floor `filelock >= 4.3.0`.**
  `requirements/poetry.txt` and `requirements/pip-audit.txt` pinned
  filelock 4.2.4, affected by 30 advisories published on 2026-12-04
  (GHSA-jcf5-mpj4-xfg8 and 29 others, all fixed in 4.3.0). Both `.in`
  files now require 4.3.0 or later and the locks carry 4.3.0, the newest
  release at least 14 days old (`--exclude-newer 2026-11-22`). Only
  filelock moved.

## [0.0.6] - 2026-12-02

### Fixed

- **`release.yml` no longer fails after creating the release.** The
  SBOM step (`anchore/sbom-action`) also tried to attach SBOMs to the
  release by downloading every artifact in the run; on mdx-gen v0.0.8 a
  build artifact came back Not Found and the job stopped before
  `cargo publish`, leaving a draft release and nothing on crates.io.
  `upload-release-assets: false` turns that off in the Rust, Python,
  Node and Go jobs; each job's own "Upload SBOM to release" step still
  attaches the SBOM.
- **A bad third-party apt index no longer fails a release.** The
  runner image's Google Chrome apt source served a bad index and
  `apt-get update` failed an ssg release on x86_64 only. The
  cross-toolchain step drops the Google Chrome and Microsoft sources
  and tolerates a residual update failure; `apt-get install` still
  fails if a package is unavailable.

### Tests

- `tests/validate.sh` checks `rust-ci.yml`'s `coverage-engine` input
  (#28), which shipped in 0.0.5 without a check: the default stays
  `ptrace`, the step passes `--engine "$ENGINE"`, it rejects values
  other than `ptrace` and `llvm`, and its script expands no `${{ }}`
  input. Each check was seen to fail on a copy with that property
  broken.
- Two checks cover the apt change: `release.yml` drops both sources
  and calls `apt-get update` only through the tolerant wrapper.

### Documentation

- CONTRIBUTING.md states the test policy: every new workflow input or
  behaviour ships with a `tests/validate.sh` check in the same pull
  request.
- A root `LICENSE` file points to `LICENSE-APACHE` and `LICENSE-MIT`
  (the licence texts are unchanged); bestpractices.dev only recognises
  a licence file named `LICENSE` or `COPYING`.
- The README links the project's OpenSSF Best Practices entry
  (bestpractices.dev project 17356), which Scorecard's CII-Best-Practices
  check reads.

## [0.0.5] - 2026-12-01

### Added

- **`rust-ci.yml` takes `coverage-engine`** (`ptrace`, the default and
  the behaviour so far, or `llvm`). tarpaulin's `ptrace` engine maps
  hits through the test binary's debug info, so a change that only
  alters codegen can make it count lines it skipped before:
  frontmatter-gen #76, a dependency-only change, went from 100% to
  99.81% because two `impl` header lines in `src/error.rs` became
  "coverable" and missed. With `llvm` (rustc's source-based coverage)
  the same commit measures 100.00%, 1,065 of 1,065 lines, and the
  `impl` headers are not counted. The default is unchanged so no caller's
  numbers move until it opts in.

### Security

- `rust-ci.yml`'s coverage step reads `cargo-features`,
  `coverage-exclude` and `coverage-exclude-packages` from environment
  variables instead of expanding them into the script.

### Changed

- Actions updated (Dependabot #27, 10 updates) and the hashed Python
  tool locks (Dependabot #26). `python-ci.yml`'s `ruff-version` and
  `mypy-version` defaults follow the new locks, 0.17.4 and 2.4.1, which
  `tests/validate.sh` checks.

### Documentation

- The README's `rust-ci.yml` inputs table lists
  `coverage-exclude-packages` and `coverage-engine`.

## [0.0.4] - 2026-11-07

### Security

- **The hashed tool locks carry no known-vulnerable version.** The
  locks in `requirements/` were regenerated (releases up to 2026-10-24)
  and now resolve for Python 3.11 and later. That clears the 105
  Dependabot alerts they raised, among them certifi (critical),
  urllib3, cryptography, dulwich, filelock, msgpack, pip, poetry and
  requests. Most fixed releases dropped Python 3.9 and 3.10, both
  end-of-life, so the old locks pinned vulnerable versions for them.
- **Breaking**: a caller that runs `python-ci.yml` (pip or poetry),
  `security.yml`'s Python audit or `docs.yml` on Python 3.9 or 3.10 can
  no longer install the hashed tools; move to 3.11 or later (the
  `python-versions` default is already `["3.11", "3.12"]`).

### Changed

- **Actions updated (Dependabot #19, 34 updates)**, most to Node 24:
  checkout 7.0.1, setup-python/setup-node 7.1.0, setup-go 7.0.0,
  setup-uv 10.3.2, upload-artifact 7.0.2, download-artifact 8.0.2,
  upload-pages-artifact 5.0.0, deploy-pages 5.0.1, codeql-action
  4.39.1, codecov 7.1.1, the docker actions, cosign-installer 4.1.2,
  action-gh-release 3.0.3, pnpm/action-setup 6.1.0. Every version
  comment now names the exact release its SHA points at.
- **Self-hosted runners need 2.327.1 or later** for the Node 24
  actions; a caller passing an older `runner` fails.
- `release.yml`: the Rust toolchain steps pass `toolchain: stable`,
  which dtolnay/rust-toolchain's master requires.
- `node-ci.yml` and `release.yml`: when `package.json` declares pnpm
  in `packageManager`, that version is used and `pnpm-version` is
  ignored; pnpm/action-setup 4 and later fail when the two differ.
- Container signing installs cosign 3, which stores signatures in the
  OCI 1.1 bundle format; verify with cosign 3.
- **Every `pip install` in the workflows is hash-pinned.** The Python
  tools (ruff, mypy, poetry with poetry-plugin-export, pip-audit, bandit,
  MkDocs, Sphinx, yamllint) install with `pip --require-hashes` from
  locks in `requirements/`, generated by `uv pip compile --universal
  --generate-hashes` from releases at least 14 days old. The reusable
  workflows fetch the locks at their own commit (`job.workflow_sha`), so
  a caller that pins a workflow by SHA pins its tools too. This clears
  the 15 Scorecard Pinned-Dependencies alerts.
- **Breaking, `python-ci.yml` with `package-manager: pip`**: the project
  installs as `pip install --require-hashes -r <requirements-file>`
  then `pip install --no-deps -e .`, instead of `pip install -e
  ".[dev]"`. The new `requirements-file` input (default
  `requirements-dev.txt`) names a hashed lock; generate it with `uv pip
  compile pyproject.toml --extra dev --universal --generate-hashes -o
  requirements-dev.txt`. The job fails with that hint when the file is
  missing.
- **Breaking, `python-ci.yml` with pip or poetry**: `ruff-version`, and
  `mypy-version` for pip, accept only the hash-pinned version (the
  default). Any other value, including `''`, still works with
  `package-manager: uv`.
- **Breaking, `docs.yml` for MkDocs and Sphinx**: a caller's
  `requirements-docs.txt` or `docs/requirements.txt` must carry hashes,
  since it installs with `--require-hashes`.

### Fixed

- **`rust-ci.yml` coverage installs cargo-tarpaulin 0.37.5.** The
  unpinned install resolved to 0.35.2, whose profile parser rejects the
  LLVM 23 profiles written by rustc 1.99 ("consistency check for reading
  counts failed"), so callers using tarpaulin's LLVM engine
  (staticweaver) failed with "No coverable lines found".
- `security.yml`: the Python audit of a Poetry project ran `poetry
  export`, which Poetry 2 moved to a plugin, so the step failed with
  "The requested command export does not exist". The poetry lock now
  includes poetry-plugin-export.

### Added

- `.github/dependabot.yml`: weekly updates for the SHA-pinned actions and
  the `requirements/` locks, each held back 14 days by `cooldown`.
- `codeql.yml`: CodeQL analysis of the workflows (the `actions`
  language) on every pull request, on main and weekly.
- `tests/validate.sh`: fails on a `pip install` without
  `--require-hashes`, on a lock a workflow fetches but `requirements/`
  lacks, and on a `ruff-version` or `mypy-version` default that differs
  from its lock.

## [0.0.3] - 2026-10-26

### Fixed

- **`rust-ci.yml` and `docs.yml` now build on the toolchain the caller
  asks for.** `dtolnay/rust-toolchain` only runs `rustup default`, and a
  caller's `rust-toolchain.toml` beats that, so a repo pinning `stable`
  there ran its MSRV and nightly jobs on stable while they reported green
  (staticdatagen's `msrv` job built with 1.99.0 while asking for 1.88.0).
  Every job that installs `inputs.rust-version` now exports
  `RUSTUP_TOOLCHAIN`, which beats the file, and fails unless `rustc` in
  use is the requested version. `tests/validate.sh` checks that every such
  install is pinned and verified.
- `release.yml`: the checkout stays clean so `cargo publish` can run (#7).
- `node-ci.yml`: test arguments reach pnpm's test script after a `--`
  separator (#5).
- `security.yml`: dependency review uses `moderate`, the value the action
  accepts, instead of `medium` (8b4bfb5).
- `rust-ci.yml` coverage: package exclusion passes `--exclude` with
  `--workspace`, and tarpaulin arguments are a bash array, so globs and
  word splitting no longer break them (738590a, 1301362, 99a39f7).

### Added

- `rust-ci.yml`: a `coverage-exclude-packages` input that leaves packages
  out of coverage (2d0f335, renamed in ee4d1cf).
- `security.yml`: an `allow-ghsas` input for the dependency-review job
  (4777ab1).
- `release.yml`: SBOMs for Python and Node are uploaded instead of
  discarded (#8), cross linkers are installed for the Linux targets (#9),
  and Rust crates publish through crates.io trusted publishing (#10).
- `node-ci.yml`: callers can opt into the `packageManager` field for pnpm
  (#12).

### Changed

- Callers whose `rust-toolchain.toml` pins `stable` now get real nightly
  rustdoc builds from `docs.yml` (its default `rust-version` is
  `nightly`), as the input always promised.
- `rust-ci.yml`: the audit job installs a prebuilt `cargo-audit` instead of
  compiling it on every run (#11).
- `python-ci.yml`: ruff and mypy versions are pinned (#6).
- This repository's own Validate workflow runs on every pull request, not
  only on workflow changes: it is a required check, so a docs-only PR
  could never merge.
- `scorecard.yml`: ossf/scorecard-action 2.5.0. 2.4.0 pulled its image
  from gcr.io, which now refuses the pull, so every Scorecard run failed.
- `go-ci.yml`, `security.yml` and `validate.yml` install staticcheck
  v0.8.2, govulncheck v1.9.0 and actionlint v1.7.12 instead of `@latest`,
  so a new tool release cannot change a caller's result overnight.
- Actions: Swatinem/rust-cache 2.9.1 (#2), setup-go and setup-node 6.4.0
  on Node 24 (#3), codecov-action 7.0.0 (#4).

## [0.0.2] - 2026-04-04

### Added

- **Go CI workflow** (`go-ci.yml`): vet, staticcheck, test, coverage, cross-platform
- **Go security audit** in `security.yml` using govulncheck
- **Go release** in `release.yml` with cross-compilation support
- **SLSA Build Level 3** attestations on all release artifacts via `actions/attest-build-provenance`
- **Sigstore container signing** in `docker.yml` via cosign (keyless OIDC)
- **Trusted Publishing** for PyPI (`pypa/gh-action-pypi-publish` with OIDC)
- **npm provenance** via `--provenance` flag on publish
- **SBOM generation** (SPDX) for all release languages, not just Docker
- **OpenSSF Scorecard** workflow (`scorecard.yml`) for self-assessment
- **ARM64 runner support** via `runner` input on all CI and security workflows
- `SECURITY.md` — vulnerability reporting and security policy
- `CHANGELOG.md` — this file
- `CONTRIBUTING.md` — contribution guide
- `examples/` — complete caller workflow examples for all languages

### Changed

- **All actions pinned by commit SHA** — no more mutable `@v4`/`@v5` tags (supply chain hardening post-CVE-2025-30066)
- **Top-level `permissions: {}`** on every workflow with granular job-level overrides (principle of least privilege)
- Python CI default package manager changed to `uv`
- Node.js default version updated to 22
- Python default version updated to 3.12
- `taiki-e/install-action` uses `@v2` with explicit `tool:` input instead of tool-specific tags

### Security

- All 34 GitHub Actions pinned by full SHA — prevents tag-mutation supply chain attacks
- Added `persist-credentials: false` to all checkouts — tokens not stored in git config
- Added `id-token: write` permissions for OIDC/Sigstore flows
- Removed `safety` from Python audit (deprecated, replaced by `pip-audit`)

## [0.0.1] - 2026-03-29

### Added

- Initial release with Rust, Python, and Node.js CI workflows
- Docker build and push pipeline
- Documentation build and deploy pipeline
- Security scanning (CodeQL, language-specific audits)
- Release automation for crates.io, PyPI, and npm
- PR labeling and stale issue management
- Dependabot and labeler configuration templates
