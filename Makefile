# Shortcuts for the everyday commands. Run `make help` to list them.

# Local-only superuser; override with `make pb PB_SUPERUSER_PASSWORD=...`.
PB_SUPERUSER_EMAIL ?= admin@lions.local
PB_SUPERUSER_PASSWORD ?= LionsLocal2026!
PB_BIN := .pocketbase/pocketbase

.DEFAULT_GOAL := help

.PHONY: help setup pb-install pb run run-demo get analyze format test test-server clean

help: ## List the available targets
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

setup: .env.local pb-install get ## First-time setup (env file, PocketBase, dependencies, git hooks)
	git config core.hooksPath tool/hooks

.env.local:
	cp .env.local.example .env.local

pb-install: ## Download PocketBase and verify its checksum
	@test -x $(PB_BIN) || tool/pb.sh install

pb: pb-install ## Start PocketBase on 127.0.0.1:8090
	PB_SUPERUSER_EMAIL='$(PB_SUPERUSER_EMAIL)' PB_SUPERUSER_PASSWORD='$(PB_SUPERUSER_PASSWORD)' tool/pb.sh serve

run: .env.local ## Run the app in Chrome (needs `make pb` in another terminal)
	./tool/run.sh

run-demo: ## Run the app with fake data, no backend
	fvm flutter run -d chrome -t lib/main_demo.dart

get: ## Install Dart dependencies
	fvm flutter pub get

analyze: ## Run the static analysis
	fvm flutter analyze

format: ## Format the code
	tool/format.sh

test: ## Run the Flutter tests
	fvm flutter test

test-server: pb-install ## Audit the API Rules and run the permission tests
	uv run tool/pb_permissions_test.py
	uv run tool/pb_check.py --bin $(PB_BIN) --tenant club --membership club_access.user

clean: ## Remove build output and coverage
	fvm flutter clean
	rm -rf coverage
