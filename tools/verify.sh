#!/usr/bin/env bash
set -euo pipefail
base="$(mktemp -d)"
echo "Logs: $base"
verify() {
    local dir="$base/$1"
    shift
    mkdir -p "$dir"
    echo "Checking $dir"
    XDG_DATA_HOME="$dir" godot --headless "$@" >"$dir/output.log" 2>&1 || { cat "$dir/output.log"; return 1; }
    if grep -E 'SCRIPT ERROR|ERROR|WARNING|FAILED' "$dir/output.log"; then return 1; fi
}
for test in tests/*.gd; do verify "test-$test" --script "$test"; done
while IFS= read -r -d '' script; do
    verify "check-$script" --check-only --script "$script"
done < <(find . -type f -name '*.gd' -print0)
verify startup --quit-after 30 res://game/main.tscn
verify balance --script tools/plan_trials.gd -- 20
cat "$base/balance/output.log"
