# Development tasks. `make check` is the single gate: it runs what the
# "Validate Workflows" CI job runs (yamllint, actionlint and the
# structural tests in tests/validate.sh). It needs actionlint and
# yamllint on PATH; see CONTRIBUTING.md.

.PHONY: help check docs

help:
	@echo "make check  run every check CI runs (tests/validate.sh)"
	@echo "make docs   regenerate the reference tables in docs/CALLERS.md"

check:
	bash tests/validate.sh

docs:
	python3 scripts/workflow-docs.py --write docs/CALLERS.md
