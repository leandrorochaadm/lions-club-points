# Shortcuts for the everyday commands. Run `make help` to list them.

.DEFAULT_GOAL := help

.PHONY: help setup run run-demo get analyze format test test-db db-migrate db-status db-verify clean

help: ## List the available targets
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

setup: .env.local get ## First-time setup (env file, dependencies, git hooks)
	git config core.hooksPath tool/hooks

.env.local:
	cp .env.local.example .env.local

run: .env.local ## Run the app in Chrome against Supabase (keys from .env.local)
	./tool/run.sh

run-demo: ## Run the app with fake data, no backend
	./tool/demo.sh

get: ## Install Dart dependencies
	fvm flutter pub get

analyze: ## Run the static analysis
	fvm flutter analyze

format: ## Format the code
	tool/format.sh

test: ## Run the Flutter tests
	fvm flutter test

test-db: ## Run the RLS tests on a throwaway local Postgres
	./tool/db_test.sh

db-migrate: ## Apply the Supabase migrations to the hosted project
	./tool/db.sh migrate

db-status: ## List migrations not applied yet (changes nothing)
	./tool/db.sh status

db-verify: ## Check that RLS is on for every table (changes nothing)
	./tool/db.sh verify

clean: ## Remove build output and coverage
	fvm flutter clean
	rm -rf coverage
