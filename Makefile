# Common tasks. Run `make help`.
APP := apps/castcasket
FLAVOR ?= dev

.PHONY: help get check test run apk wireless

help:
	@echo "make get          install dependencies"
	@echo "make check        format check + analyze + all tests (same as CI)"
	@echo "make run          run on the connected phone (FLAVOR=dev|prod)"
	@echo "make apk          build a release APK (FLAVOR=dev|prod)"
	@echo "make wireless     reconnect to the phone over Wi-Fi (see docs/SETUP.md)"

get:
	flutter pub get

check: get
	dart format --output=none --set-exit-if-changed .
	flutter analyze
	cd packages/app_core && flutter test
	cd packages/castcasket_api && dart test
	cd $(APP) && flutter test

test: check

run:
	cd $(APP) && flutter run --flavor $(FLAVOR) --dart-define-from-file=config/$(FLAVOR).json

apk:
	cd $(APP) && flutter build apk --release --flavor $(FLAVOR) --dart-define-from-file=config/$(FLAVOR).json

wireless:
	./tool/adb-wireless.sh
