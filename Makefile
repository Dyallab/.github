# Base gate. Stack overlays provide `Makefile.stack` with:
#   FMT_CMD, BUILD_CMD, LINT_CMD, TEST_CMD, SKILLS_CMD, DOCS_CMD
# Commands must be CI-safe and must not modify tracked files.
# Repos with no stack-owned code (org meta repos) declare it with an empty
# `.nostack` file at the root; the four stack-owned targets below then skip
# with a warning instead of failing. A missing Makefile.stack without
# `.nostack` still fails, so broken projects stay loud.
SHELL := /bin/bash
.DEFAULT_GOAL := help
MISE ?= mise

-include Makefile.stack

# skip when there is no stack file and the repo opted out; empty otherwise.
# A present stack file with empty variables still fails (see each target).
STACKLESS := $(if $(wildcard Makefile.stack),,$(if $(wildcard .nostack),skip,fail))

SKILLS_CMD ?= bash scripts/check-skills.sh
DOCS_CMD ?= bash scripts/check-docs.sh

.PHONY: help setup check fmt build lint test skills docs portability

help: ## Show available targets
	@awk 'BEGIN {FS = ":.*## "}; /^[a-zA-Z_-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## Install the pinned toolchain and git hooks
	$(MISE) install
	$(MISE) exec -- lefthook install

check: fmt build lint test skills docs portability ## Run the full gate in order

# Stack-owned targets run $(CMD) when set; otherwise they skip with a
# warning on .nostack repos and fail loudly everywhere else. The $(if)
# form keeps values with shell quotes intact and never expands empty.
fmt: ## Check formatting (FMT_CMD)
	@$(if $(FMT_CMD),$(FMT_CMD),$(if $(filter skip,$(STACKLESS)),echo "fmt: skipped (.nostack: no stack-owned code)" >&2,echo "FMT_CMD is not set; add Makefile.stack for this stack" >&2; exit 1))

build: ## Build (BUILD_CMD)
	@$(if $(BUILD_CMD),$(BUILD_CMD),$(if $(filter skip,$(STACKLESS)),echo "build: skipped (.nostack: no stack-owned code)" >&2,echo "BUILD_CMD is not set; add Makefile.stack for this stack" >&2; exit 1))

lint: ## Lint (LINT_CMD)
	@$(if $(LINT_CMD),$(LINT_CMD),$(if $(filter skip,$(STACKLESS)),echo "lint: skipped (.nostack: no stack-owned code)" >&2,echo "LINT_CMD is not set; add Makefile.stack for this stack" >&2; exit 1))

test: ## Run tests (TEST_CMD)
	@$(if $(TEST_CMD),$(TEST_CMD),$(if $(filter skip,$(STACKLESS)),echo "test: skipped (.nostack: no stack-owned code)" >&2,echo "TEST_CMD is not set; add Makefile.stack for this stack" >&2; exit 1))

skills: ## Validate skills (SKILLS_CMD)
	@test -n "$(SKILLS_CMD)" || { echo "SKILLS_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(SKILLS_CMD)

docs: ## Check docs (DOCS_CMD)
	@test -n "$(DOCS_CMD)" || { echo "DOCS_CMD is not set; add Makefile.stack for this stack" >&2; exit 1; }
	$(DOCS_CMD)

portability: ## Check shell portability (Arch Linux and macOS)
	bash scripts/check-portability.sh
