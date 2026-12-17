# Common tasks. Run `make help` to list them.

BUNDLE_ID := com.cubeapm.cubeshop.ios.swiftui
# Simulator to use. List them with: xcrun simctl list devices available
DEVICE ?= iPhone 17
DERIVED := build
APP := $(DERIVED)/Build/Products/Debug-iphonesimulator/CubeShop.app

.PHONY: help backend backend-stop generate build boot install run stop scenario background logs

help: ## List the available targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

backend: ## Start the sample backend on port 8000
	docker compose up -d --build

backend-stop: ## Stop the sample backend
	docker compose down

generate: ## Generate CubeShop.xcodeproj from project.yml
	xcodegen generate

build: generate ## Build the app for the simulator
	xcodebuild -project CubeShop.xcodeproj -scheme CubeShop \
		-destination 'platform=iOS Simulator,name=$(DEVICE)' \
		-derivedDataPath $(DERIVED) -quiet build

boot: ## Boot the simulator and open the Simulator app
	xcrun simctl boot "$(DEVICE)" 2>/dev/null || true
	-open "$$(dirname "$$(xcrun --find xcodebuild)")/../../Applications/Simulator.app"

install: build boot ## Build and install the app on the simulator
	xcrun simctl install "$(DEVICE)" $(APP)

run: install ## Install and launch the app
	xcrun simctl launch "$(DEVICE)" $(BUNDLE_ID)

stop: ## Quit the app (send it to the background first, see README)
	xcrun simctl terminate "$(DEVICE)" $(BUNDLE_ID)

scenario: ## Run a scenario by id, e.g. make scenario S=http-server-error
	@test -n "$(S)" || (echo "usage: make scenario S=<id>  (ids are listed in README)"; exit 1)
	xcrun simctl spawn "$(DEVICE)" notifyutil -p "$(BUNDLE_ID).scenario.$(S)"

background: ## Send the app to the background (ends the session, sends buffered data)
	xcrun simctl launch "$(DEVICE)" com.apple.Preferences

logs: ## Stream the app's own logs
	xcrun simctl spawn "$(DEVICE)" log stream --level debug --predicate 'subsystem == "$(BUNDLE_ID)"'
