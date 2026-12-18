.PHONY: test

# Run the test suite. Filter by spec filename with: make test FILTER=todo
test:
	nvim --headless -u NONE -l tests/run.lua $(FILTER)
