.PHONY: test app run clean

test:
	swift test

app:
	./scripts/bundle.sh

run: app
	open build/RemOut.app

clean:
	rm -rf .build build
