#!/usr/bin/env bash
# Runs every test group in parallel. Set GODOT if the binary isn't found automatically.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
logs="$(mktemp -d)"
"$GODOT" --headless --path . --import > "$logs/import.log" 2>&1
pids=(); groups=(movement bolts shockwave damage difficulty flow victory touch stages enemies boss endless foundry workshop)
for group in "${groups[@]}"; do
	"$GODOT" --headless --fixed-fps 60 --quit-after 30000 --path . res://tests/test_suite.tscn -- "$group" > "$logs/$group.log" 2>&1 &
	pids+=($!)
done
status=0
for i in "${!groups[@]}"; do
	log="$logs/${groups[$i]}.log"
	wait "${pids[$i]}" || status=1
	grep -E "FAIL|checks," "$log" || { echo "${groups[$i]}: did not finish"; status=1; }
	grep -A6 -E "SCRIPT ERROR|^ERROR: (Can't|Failed|Cannot|Condition|Parameter)" "$log" && status=1
done
[ $status -eq 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $status
