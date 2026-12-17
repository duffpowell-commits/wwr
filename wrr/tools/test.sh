#!/usr/bin/env bash
# Rule tests. Prints TESTS PASS only when every check passes and no script error happened.
cd "$(dirname "$0")/.."
timeout 600 godot --headless --path . --import > /dev/null 2>&1
out=$(timeout 600 godot --headless --path . --script tests/run_tests.gd 2>&1)
echo "$out" | grep -v '^LOG:'
if echo "$out" | grep -q "SCRIPT ERROR\|Parse Error\|Compile Error"; then echo "TESTS FAIL (script error)"; exit 1; fi
if echo "$out" | grep -q "^ALL PASS (0 failed)"; then echo "TESTS PASS"; else echo "TESTS FAIL"; exit 1; fi
