#!/usr/bin/env bash
# Render marketing captures from the hook scene, headless (no GPU needed).
#
#   tools/render.sh shots            all preset stills -> out/shots/*.png
#   tools/render.sh shot NAME        one preset still
#   tools/render.sh clip NAME [FPS]  one preset clip -> out/clips/NAME/*.png
#                                    plus out/clips/NAME.mp4 and .gif (needs ffmpeg)
#   tools/render.sh capsules         Steam store and library images, logos and
#                                    icons -> out/capsules/ (game/marketing/capsules.gd)
#   tools/render.sh capsule NAME     one capsule only
#
# Needs Godot 4.8 (set GODOT=/path/to/godot if it is not on PATH) and,
# on a machine without a display, xvfb-run.
set -euo pipefail
cd "$(dirname "$0")/.."
# Keep Godot from importing the renders as project assets.
mkdir -p out && touch out/.gdignore
GODOT="${GODOT:-godot}"
RES="${RES:-1920x1080}"
ENGINE_ARGS=()
run() {
	local cmd=("$GODOT" --path . res://game/scenes/hook_scene.tscn --rendering-driver opengl3 --resolution "$RES" "${ENGINE_ARGS[@]}" -- "$@")
	if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
		xvfb-run -a -s "-screen 0 ${RES}x24" "${cmd[@]}"
	else
		"${cmd[@]}"
	fi
}
case "${1:-shots}" in
	shots) run --shots ;;
	shot) run "--shot=$2" ;;
	clip)
		name="$2"
		fps="${3:-30}"
		dir="out/clips/$name"
		rm -rf "$dir" && mkdir -p "$dir"
		ENGINE_ARGS=(--write-movie "$dir/frame.png" --fixed-fps "$fps" --disable-vsync)
		run "--clip=$name"
		ffmpeg -loglevel error -y -framerate "$fps" -i "$dir/frame%08d.png" \
			-c:v libx264 -pix_fmt yuv420p -crf 16 -preset slow "out/clips/$name.mp4"
		ffmpeg -loglevel error -y -framerate "$fps" -i "$dir/frame%08d.png" \
			-vf "fps=20,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=160:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
			"out/clips/$name.gif"
		ls -la "out/clips/$name.mp4" "out/clips/$name.gif"
		;;
	capsules)
		# Capsules resize the window themselves; the screen must fit the largest.
		RES=3840x1800 run --capsules
		ffmpeg -loglevel error -y -i out/capsules/icon_256.png out/capsules/client_icon.ico
		ls out/capsules
		;;
	capsule) RES=3840x1800 run "--capsule=$2" ;;
	*) echo "usage: $0 shots | shot NAME | clip NAME [FPS] | capsules | capsule NAME" >&2; exit 1 ;;
esac
