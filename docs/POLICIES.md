# Policies and stability

## Versioning

Releases follow the portfolio standard (`AGENTS.md` section 3 in
[sebastienrousseau/standards](https://github.com/sebastienrousseau/standards)):
they started at `0.0.1` and rise by `0.0.1` each time. A release is a
signed annotated tag `v<version>` on `main`, published as
`pipelines <version>`, made from the single `feat/v<version>` pull
request.

## What callers can rely on

A caller pins a workflow by a release's full commit SHA
([CALLERS.md](CALLERS.md)), so a release never changes under it. Between
releases, the contract of each reusable workflow is:

- its file name under `.github/workflows/`;
- the names, types and defaults of its inputs, and its secrets and
  outputs;
- the token permissions its jobs ask for (a caller must grant them);
- what it checks or publishes for a given set of inputs.

Removing or renaming any of these, changing a default so that existing
callers behave differently, or asking for a wider permission is a
breaking change, and the CHANGELOG entry of the release says so.

## Minimum toolchain

| Requirement | Version | Why |
| :--- | :--- | :--- |
| GitHub Actions | GitHub-hosted runners, `ubuntu-latest` by default | The CI workflows and `security.yml` take their runner from the `runner` input, so `ubuntu-24.04-arm` works too |
| Python (in `python-ci.yml`) | 3.11 or later | The hash-pinned tool locks in `requirements/` resolve for 3.11 and later; 3.9 and 3.10 are end of life and several locked packages no longer support them |
| actionlint (development) | 1.7.12 | The version CI installs |
| yamllint (development) | as locked in `requirements/yamllint.txt` | Installed with `--require-hashes` |

The Python floor rises only in a release whose CHANGELOG says so.

## Dependencies

- **Actions** are pinned by full commit SHA with a version comment;
  `tests/validate.sh` fails on a mutable tag.
- **Python tools** install with `pip --require-hashes` from the locks in
  `requirements/`, which the reusable workflows fetch at their own commit.
- **Updates** come from Dependabot, with a 14-day cooldown, as pull
  requests that go through the same checks.
- **A new dependency** of any kind, an Action included, needs the
  maintainer's approval by name.
