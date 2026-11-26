# Base gate. Stack overlays provide `Makefile.stack` with:
#   FMT_CMD, BUILD_CMD, LINT_CMD, TEST_CMD, SKILLS_CMD, DOCS_CMD
# Commands must be CI-safe and must not modify tracked files.
SHELL := /bin/bash
.DEFAULT_GOAL := help
MISE ?= mise

-include Makefile.stack

SKILLS_CMD ?= bash scripts/check-skills.sh

.PHONY: help setup check fmt build lint test skills docs portability

help: ## Show available targets
	@awk 'BEGIN {FS = ":.*## "}; /^[a-zA-Z_-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## Install the pinned toolchain and git hooks
	$(MISE) install
	$(MISE) exec -- lefthook install

check: fmt build lint test skills docs portability ## Run the full gate in order

fmt: ## Check formatting (FMT_CMD)
	@test -n "$(FMT_CMD)" || { echo "FMT_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(FMT_CMD)

build: ## Build (BUILD_CMD)
	@test -n "$(BUILD_CMD)" || { echo "BUILD_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(BUILD_CMD)

lint: ## Lint (LINT_CMD)
	@test -n "$(LINT_CMD)" || { echo "LINT_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(LINT_CMD)

test: ## Run tests (TEST_CMD)
	@test -n "$(TEST_CMD)" || { echo "TEST_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(TEST_CMD)

skills: ## Validate skills (SKILLS_CMD)
	@test -n "$(SKILLS_CMD)" || { echo "SKILLS_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(SKILLS_CMD)

docs: ## Check docs (DOCS_CMD)
	@test -n "$(DOCS_CMD)" || { echo "DOCS_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(DOCS_CMD)

portability: ## Check shell portability (Arch Linux and macOS)
	bash scripts/check-portability.sh
