WEB_DIR := apps/web
API_DIR := apps/api
API_MANIFEST := $(API_DIR)/Cargo.toml

.DEFAULT_GOAL := help
.PHONY: help install hooks dev-web dev-api start-web build lint check test test-web test-api fmt fmt-check clippy precommit add-web add-web-dev add-api

help: ## show available targets
	@grep -E '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*## "}{printf "  %-22s %s\n", $$1, $$2}'

install: ## install web dependencies with Bun
	cd "$(WEB_DIR)" && bun install

hooks: ## use the checked-in git hooks from .githooks
	git config core.hooksPath .githooks

dev-web: ## run the Next.js dev server with Bun
	cd "$(WEB_DIR)" && bun run dev

dev-api: ## run the Rust Axum API server with Cargo
	cargo run --manifest-path "$(API_MANIFEST)"

start-web: ## start the production Next.js server with Bun
	cd "$(WEB_DIR)" && bun run start

build: ## build the Next.js web app with Bun
	cd "$(WEB_DIR)" && bun run build

lint: ## lint the Next.js web app with ESLint via Bun
	cd "$(WEB_DIR)" && bun run lint

check: ## typecheck the web app and cargo check the API
	cd "$(WEB_DIR)" && bun run typecheck
	cargo check --manifest-path "$(API_MANIFEST)" --all-targets

test: test-web test-api ## run all web and API tests

test-web: ## run web tests with Bun
	cd "$(WEB_DIR)" && bun test --pass-with-no-tests

test-api: ## run Rust API tests with Cargo
	cargo test --manifest-path "$(API_MANIFEST)"

fmt: ## format Rust API code with cargo fmt
	cargo fmt --manifest-path "$(API_MANIFEST)"

fmt-check: ## check Rust API formatting with cargo fmt
	cargo fmt --manifest-path "$(API_MANIFEST)" --check

clippy: ## lint the Rust API with Clippy (warnings denied)
	cargo clippy --manifest-path "$(API_MANIFEST)" --all-targets -- -D warnings

precommit: ## run all checks required before committing
	@$(MAKE) --no-print-directory test
	@$(MAKE) --no-print-directory fmt-check
	@$(MAKE) --no-print-directory clippy
	@$(MAKE) --no-print-directory build
	@$(MAKE) --no-print-directory lint
	@$(MAKE) --no-print-directory check

add-web: ## add web dependencies with Bun, e.g. make add-web ARGS="clsx"
	cd "$(WEB_DIR)" && bun add $(ARGS)

add-web-dev: ## add web dev dependencies with Bun, e.g. make add-web-dev ARGS="@types/node"
	cd "$(WEB_DIR)" && bun add -d $(ARGS)

add-api: ## add Rust API crates with Cargo, e.g. make add-api ARGS="axum"
	cargo add --manifest-path "$(API_MANIFEST)" $(ARGS)
