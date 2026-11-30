.PHONY: test app app-uitest ui-test run clean

test:
	swift test

app:
	./scripts/bundle.sh

app-uitest:
	./scripts/bundle.sh uitest

# Needs Accessibility permission for the test runner and an unlocked screen.
# UI_TEST_ARGS carries extra xcodebuild flags, e.g. -only-testing:RemOutUITests/AppsTests (CI uses it to shard).
ui-test: app-uitest
	cd UITests && xcodegen generate
	xcodebuild test -project UITests/RemOutUITests.xcodeproj -scheme RemOutUITests \
		-destination 'platform=macOS' -derivedDataPath build/DerivedData $(UI_TEST_ARGS)

run: app
	open build/RemOut.app

clean:
	rm -rf .build .build-uitest build
