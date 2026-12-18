#!/usr/bin/env bash
# Render marketing captures from the hook scene, headless (no GPU needed).
#
#   tools/render.sh shots            all preset stills -> out/shots/*.png
#   tools/render.sh shot NAME        one preset still
#
# Needs Godot 4.8 (set GODOT=/path/to/godot if it is not on PATH) and,
# on a machine without a display, xvfb-run.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
RES="${RES:-1920x1080}"
run() {
	local cmd=("$GODOT" --path . --rendering-driver opengl3 --resolution "$RES" -- "$@")
	if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
		xvfb-run -a -s "-screen 0 ${RES}x24" "${cmd[@]}"
	else
		"${cmd[@]}"
	fi
}
case "${1:-shots}" in
	shots) run --shots ;;
	shot) run "--shot=$2" ;;
	*) echo "usage: $0 shots | shot NAME" >&2; exit 1 ;;
esac
