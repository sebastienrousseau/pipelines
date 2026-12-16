<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

<p align="center">
  <img src="https://cloudcdn.pro/pipelines/v1/logos/pipelines.svg" alt="Pipelines logo" width="128" />
</p>

<h1 align="center">Pipelines</h1>

<p align="center">
  Reusable GitHub Actions workflows for Rust, Python, Node.js and Go repositories: CI, security audits, signed releases, container images and documentation, with every action pinned by commit SHA and every token scoped to the job.
</p>

<p align="center">
  <a href="https://github.com/sebastienrousseau/pipelines/actions"><img src="https://img.shields.io/github/actions/workflow/status/sebastienrousseau/pipelines/validate.yml?style=for-the-badge&logo=github" alt="Build" height="28" /></a>
  <a href="https://github.com/sebastienrousseau/pipelines/releases"><img src="https://img.shields.io/github/v/release/sebastienrousseau/pipelines?style=for-the-badge&color=fc8d62&logo=githubactions" alt="Registry" height="28" /></a>
  <a href="docs/CALLERS.md"><img src="https://img.shields.io/badge/docs-caller%20guide-blue?style=for-the-badge&labelColor=555555&logo=markdown" alt="Docs" height="28" /></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/sebastienrousseau/pipelines"><img src="https://img.shields.io/ossf-scorecard/github.com/sebastienrousseau/pipelines?style=for-the-badge&label=OpenSSF%20Scorecard&logo=openssf" alt="OpenSSF Scorecard" height="28" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0%20OR%20MIT-blue.svg?style=for-the-badge" alt="License: Apache-2.0 OR MIT" height="28" /></a>
  <a href="https://github.com/sebastienrousseau/pipelines/blob/main/docs/POLICIES.md"><img src="https://img.shields.io/badge/Python-3.11%2B-93450a.svg?style=for-the-badge&logo=githubactions" alt="Python 3.11 or later in python-ci.yml" height="28" /></a>
</p>

---

## Contents

**Getting started**

- [Install](#install): one `uses:` line, pinned by commit SHA
- [Requirements](#requirements): toolchain floor, platforms
- [Quick Start](#quick-start): a complete CI workflow for a Rust crate

**The Pipelines ecosystem**

- [The Pipelines ecosystem](#the-pipelines-ecosystem): the reusable workflows, templates, examples and tool locks

**Library reference**

- [Capabilities at a glance](#capabilities-at-a-glance): the current surface by theme
- [Ecosystem comparison](#ecosystem-comparison): why there is none
- [Benchmarks](#benchmarks): why there are none
- [Features](#features): what each workflow does
- [Configuration](#configuration): inputs, secrets and permissions
- [Examples](#examples): complete caller workflows

**Operational**

- [When not to use Pipelines](#when-not-to-use-pipelines): limitations
- [Development](#development): make targets, CI
- [Security](#security): guarantees and compliance
- [Documentation](#documentation): all reference docs
- [Stability guarantees](#stability-guarantees): SemVer axis, output stability, minimum toolchain discipline
- [License](#license)

---

## Install

### As a GitHub Actions library

Call a workflow from a job in your repository, pinned by the full commit
SHA of a release with its version as a comment:

```yaml
jobs:
  ci:
    uses: sebastienrousseau/pipelines/.github/workflows/rust-ci.yml@b73a5af562ddcf95b021cbafd22a583a78dde4a4 # v0.0.6
```

A branch or tag can move under you; a commit cannot. Dependabot's
`github-actions` ecosystem moves the SHA and the comment together when a
release ships. Find a release's commit with
`gh api repos/sebastienrousseau/pipelines/commits/v0.0.6 --jq .sha`.

Copy the templates for dependency updates and pull request labels:

```bash
cp templates/dependabot.yml .github/dependabot.yml
cp templates/labeler.yml    .github/labeler.yml
```

---

## Requirements

| Requirement | Version | Why |
| :--- | :--- | :--- |
| GitHub Actions | GitHub-hosted runners, `ubuntu-latest` by default | The CI workflows and `security.yml` take a `runner` input, for example `ubuntu-24.04-arm` |
| Python | 3.11 or later, in `python-ci.yml` | The hash-pinned tool locks in `requirements/` resolve for 3.11 and later |
| Token permissions | as listed per workflow in [docs/CALLERS.md](docs/CALLERS.md) | A called workflow can use only what the calling job grants |

The policy behind each floor is in [docs/POLICIES.md](docs/POLICIES.md).

---

## Quick Start

```yaml
# .github/workflows/ci.yml
name: CI

on:
  push:
    branches: [main]
  pull_request:

permissions: {}

jobs:
  ci:
    uses: sebastienrousseau/pipelines/.github/workflows/rust-ci.yml@b73a5af562ddcf95b021cbafd22a583a78dde4a4 # v0.0.6
    permissions:
      contents: read
    with:
      run-coverage: true
    secrets:
      CODECOV_TOKEN: ${{ secrets.CODECOV_TOKEN }}

  security:
    uses: sebastienrousseau/pipelines/.github/workflows/security.yml@b73a5af562ddcf95b021cbafd22a583a78dde4a4 # v0.0.6
    permissions:
      contents: read
      security-events: write
    with:
      language: rust
```

This runs `cargo fmt`, clippy, the tests, `cargo audit` and coverage on
every push to `main` and every pull request, then the Rust audits,
CodeQL and, on pull requests, dependency review. The `CODECOV_TOKEN`
secret is optional; without it the coverage report is not uploaded.

---

## The Pipelines ecosystem

Every workflow is called with `workflow_call`; the templates and examples
are copied into the calling repository.

| Component | Purpose | Use case |
| :--- | :--- | :--- |
| `rust-ci.yml` | fmt, clippy, tests, cargo-audit, coverage (cargo-tarpaulin), optional macOS and Windows | Rust crates and workspaces |
| `python-ci.yml` | ruff, mypy, pytest across a version matrix, coverage threshold; uv, pip or poetry | Python packages |
| `node-ci.yml` | lint, type check, tests, build; npm, pnpm or yarn | Node.js and TypeScript packages |
| `go-ci.yml` | go vet, staticcheck, tests, coverage, optional macOS and Windows | Go modules |
| `security.yml` | cargo-audit and cargo-deny, pip-audit and bandit, npm audit, govulncheck, CodeQL, dependency review | Any of the four languages, detected or named |
| `release.yml` | Build, SBOM (SPDX), build provenance, publish to crates.io, PyPI or npm, Go cross-compilation | Tag-triggered releases |
| `docker.yml` | Multi-platform build and push, cosign keyless signing, SBOM, Trivy scan | Container images on GHCR or Docker Hub |
| `docs.yml` | rustdoc, MkDocs, Sphinx or static docs, deployed to GitHub Pages or Cloudflare Workers | Project documentation sites |
| `labeler.yml` | Labels pull requests by changed paths | Triage |
| `stale.yml` | Marks and closes stale issues and pull requests | Backlog hygiene |
| [`templates/`](templates/) | `dependabot.yml` and `labeler.yml` to copy | Dependency updates and labels in the caller |
| [`examples/`](examples/) | Complete caller workflows | Starting a new repository |
| [`requirements/`](requirements/) | Hash-pinned locks for the Python tools the workflows install | `pip --require-hashes` in every job |

---

## Capabilities at a glance

| Area | Capability | Status |
| :--- | :--- | :--- |
| CI | Rust, Python, Node.js and Go pipelines with coverage | Stable |
| CI | `runner` input for ARM64 and other labels | Stable |
| Security | Language audits, CodeQL, dependency review | Stable |
| Releases | crates.io, PyPI and npm publishing with build provenance and SBOM | Stable |
| Containers | Multi-platform images, cosign signatures, Trivy | Stable |
| Docs | GitHub Pages deploy | Stable |
| Docs | Cloudflare Workers deploy, 301 redirects, CSP headers | Unreleased (after v0.0.6) |
| Supply chain | Actions pinned by SHA, Python tools by hash | Stable |

---

## Ecosystem comparison

This section does not apply: Pipelines is one portfolio's shared CI
configuration, not a product offered against alternatives, and no
comparison is claimed.

---

## Benchmarks

This section does not apply: the workflows' run time depends on the
calling repository, and no performance claim is made.

---

## Features

- **Least privilege.** Every workflow sets `permissions: {}` at the top
  and grants each job only what it needs; [docs/CALLERS.md](docs/CALLERS.md)
  lists what a caller must grant.
- **Pinned supply chain.** Every action is pinned by commit SHA, and
  every `pip install` uses `--require-hashes` with the locks in
  `requirements/`, fetched at the workflow's own commit, so the locks
  apply to callers too.
- **Signed and attested output.** `release.yml` attaches build
  provenance (`actions/attest-build-provenance`) and an SPDX SBOM, and
  publishes by trusted publishing (OIDC) to PyPI and crates.io and with
  `--provenance` to npm; `docker.yml` signs images with cosign, keyless.
- **Bounded runs.** Every job has `timeout-minutes`, and checkouts are
  shallow with `persist-credentials: false`.
- **Inputs reach scripts through the environment.** Workflow inputs are
  passed to `run:` steps as environment variables, never spliced into
  the script; `tests/validate.sh` checks this for `docs.yml` and the
  coverage step of `rust-ci.yml`.

---

## Configuration

Each workflow is configured by its inputs, with defaults chosen so a
bare call works. [docs/CALLERS.md](docs/CALLERS.md) lists every input,
secret, output and required permission, generated from the workflow
files. The inputs shared by the CI workflows:

| Input | Default | Effect |
| :--- | :--- | :--- |
| `runner` | `ubuntu-latest` | Runner label, for example `ubuntu-24.04-arm` |
| `timeout-minutes` | `15` (`20` in `rust-ci.yml`) | Timeout of the main job |
| `run-coverage` | `false` | Coverage report (`test-coverage` in `node-ci.yml`) |

Secrets are all optional: `CODECOV_TOKEN` for coverage upload, registry
tokens in `release.yml` only where trusted publishing is not set up,
Docker Hub credentials only for `docker.io`, and the Cloudflare ones only
for `docs.yml` with `host: cloudflare`.

---

## Examples

| File | Calls |
| :--- | :--- |
| [`examples/rust-caller.yml`](examples/rust-caller.yml) | `rust-ci.yml`, `security.yml`, `docs.yml` |
| [`examples/python-caller.yml`](examples/python-caller.yml) | `python-ci.yml`, `security.yml`, `release.yml` |
| [`examples/node-caller.yml`](examples/node-caller.yml) | `node-ci.yml`, `security.yml`, `release.yml` |
| [`examples/static-docs-caller.yml`](examples/static-docs-caller.yml) | `docs.yml` (`type: static`, `build-command`, `host: cloudflare`) |
| [`examples/go-caller.yml`](examples/go-caller.yml) | `go-ci.yml`, `security.yml` |
| [`examples/docker-caller.yml`](examples/docker-caller.yml) | `docker.yml` |
| [`examples/full-stack.yml`](examples/full-stack.yml) | CI, security, docs, release, labeler and stale together |

---

## When not to use Pipelines

- Only GitHub Actions. There is nothing for GitLab CI, Jenkins or other
  systems.
- The tool choices are fixed: cargo-tarpaulin for Rust coverage, ruff
  and mypy for Python, staticcheck for Go. A project that needs other
  tools writes its own workflow.
- Python projects on 3.9 or 3.10 cannot use the locked tools with `pip`
  or `poetry`.
- Versions are `0.0.x`, and the workflows are shaped by one portfolio's
  needs. Pin a release and read the CHANGELOG before moving the pin.

---

## Development

```bash
make check    # every check CI runs: yamllint, actionlint, tests/validate.sh
make docs     # regenerate the reference tables in docs/CALLERS.md
```

`make check` needs `actionlint` and `yamllint` on `PATH`. CI runs the same
checks in the "Validate Workflows" job, a required check on `main`, and
CodeQL analyses the workflows on every pull request. Every new input or
behaviour ships with a check in `tests/validate.sh`. There is no fuzzing:
the only parsers read this repository's own workflow files
(`scripts/workflow-docs.py`) or the rustdoc output the same job has just
built from the caller's code (`docs.yml`), never input from outside the
run. See [CONTRIBUTING.md](CONTRIBUTING.md) for the pinning rules.

---

## Security

The workflows run with `permissions: {}` by default, pin every action by
commit SHA and every Python tool by hash, and keep credentials out of
checkouts. Dependabot updates actions and locks with a 14-day cooldown,
and CodeQL and the OpenSSF Scorecard run on `main`. From the release
after v0.0.6, each release of this repository carries a source archive,
its build provenance (`.intoto.jsonl`) and a `SHA256SUMS` signed with
Sigstore (`SHA256SUMS.sigstore.json`), attached by
`.github/workflows/release-assets.yml`.

The project holds the
[OpenSSF Best Practices passing badge](https://www.bestpractices.dev/projects/17356).

Report vulnerabilities according to [`SECURITY.md`](SECURITY.md).

---

## Documentation

- [docs/CALLERS.md](docs/CALLERS.md): how to call each workflow; every input, secret, output and permission
- [docs/POLICIES.md](docs/POLICIES.md): versioning, the caller contract, minimum toolchain, dependencies
- [CONTRIBUTING.md](CONTRIBUTING.md): pinning rules, tool locks, workflow requirements
- [SECURITY.md](SECURITY.md): reporting and security controls
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- [CHANGELOG.md](CHANGELOG.md)

---

## Stability guarantees

Versions rise by `0.0.1` per release. A caller pins a release's commit,
so a release never changes under it. A workflow's file name, its inputs
with their types and defaults, its secrets and outputs, and the
permissions it asks for are the contract: removing or renaming one,
changing a default's behaviour or asking for a wider permission is
breaking, and the CHANGELOG says so. The Python floor is 3.11 and rises
only in a release whose CHANGELOG says so. Details in
[docs/POLICIES.md](docs/POLICIES.md).

---

## License

Dual-licensed under either:

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT License ([LICENSE-MIT](LICENSE-MIT) or <https://spdx.org/licenses/MIT.html>)

at your option.
