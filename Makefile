# Repo command kit. Real logic lives in scripts/*.sh (and scripts/smoke.mjs /
# scripts/check-json.py) so the same targets work in Windows Git Bash.
# Run `make help` to list targets.

.PHONY: help lint test build smoke verify e2e secrets size json

help: ## Show this help
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "%-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo "RESULT help: targets=10"

lint: ## Run ESLint, Prettier, and Astro typecheck
	@bash scripts/lint.sh

test: ## Run SEO, CSP, and HTML checks against dist/
	@bash scripts/test.sh

build: ## Build the static site into dist/
	@bash scripts/build.sh

smoke: ## Serve dist/ locally and fetch key URLs
	@bash scripts/smoke.sh

verify: ## Run all checks, writing logs to .verify/ and a summary table
	@bash scripts/verify.sh

e2e: ## Run the optional Playwright browser review (skips if no browser and ALLOW_NO_BROWSER=1)
	@bash scripts/e2e.sh

secrets: ## Scan the working tree for secrets with gitleaks
	@bash scripts/secrets.sh

size: ## Fail if dist/ or public/ exceeds size budgets or the CV is missing
	@bash scripts/size.sh

json: ## Check every JSON file outside node_modules/, dist/, and .astro/ parses
	@bash scripts/json.sh
