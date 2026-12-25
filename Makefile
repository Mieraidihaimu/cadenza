.PHONY: generate build test run clean

generate:
	xcodegen generate

build: generate
	xcodebuild -project Cadenza.xcodeproj -scheme Cadenza -configuration Debug -destination 'platform=macOS' -derivedDataPath build build

test: generate
	xcodebuild -project Cadenza.xcodeproj -scheme Cadenza -configuration Debug -destination 'platform=macOS' -derivedDataPath build test

run: build
	open build/Build/Products/Debug/Cadenza.app

clean:
	rm -rf build Cadenza.xcodeproj
