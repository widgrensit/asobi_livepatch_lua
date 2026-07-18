#!/usr/bin/env bash
# Live-patch the running Live Patch match. Swaps the scoring rule and nudges the
# mode script's mtime so Asobi's per-tick reload picks it up on the next tick.
# The running match keeps its players and their scores so far; only the score()
# rule changes, and nobody reconnects.
#
#   ./patch.sh flat | speed | streak
set -euo pipefail

rule="${1:-}"
dir="$(cd "$(dirname "$0")/lua" && pwd)"
src="$dir/rules/${rule}.lua"
if [ ! -f "$src" ]; then
	echo "usage: $0 <flat|speed|streak>" >&2
	exit 1
fi

# Atomic swap of the rule file...
tmp="$(mktemp "$dir/.score.XXXXXX")"
cat "$src" >"$tmp"
mv "$tmp" "$dir/score.lua"

# ...then bump match.lua's mtime: the reload primitive polls the mode script's
# mtime, so this is what makes the running match re-require the new rule.
touch "$dir/match.lua"

echo "Patched scoring rule -> ${rule}. Watch the running match re-score - same players, nobody reconnects."
