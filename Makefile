# Task-runner contract. `make check` is the definition of green.
# The tools are pinned in mise.toml (`mise install`).
SHELL := bash
.SHELLFLAGS := -euo pipefail -c
.DEFAULT_GOAL := check-fast

SCRIPTS := $(wildcard *.sh test/*.sh)

.PHONY: help fmt lint test audit check-fast check

help: ## list targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*##' '{printf "  %-12s %s\n", $$1, $$2}'

fmt: ## format the scripts in place
	shfmt -w -i 2 -ci $(SCRIPTS)

lint: ## script format, shellcheck, workflows
	shfmt -d -i 2 -ci $(SCRIPTS)
	shellcheck $(SCRIPTS)
	actionlint

test: ## the action's scripts, with the fleetlint on PATH
	test/run.sh
	test/paths.sh

audit: ## secrets in the history
	gitleaks git --no-banner --redact .

check-fast: lint test ## before every commit
	fleetlint check --fail-on error

check: lint test audit ## definition of green
	fleetlint check --fail-on error
