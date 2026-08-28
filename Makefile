.PHONY: verify run container-verify

verify:
	dart format --output=none --set-exit-if-changed lib test
	flutter analyze
	flutter test
	flutter build apk --release

run:
	flutter run

container-verify:
	docker build -t lensrelay-flutter-camera-sync .
	docker run --rm lensrelay-flutter-camera-sync

