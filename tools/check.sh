#!/usr/bin/env bash
# Checks script parsing and size. Usage:
# tools/check.sh [mods|tools|all|warnings] [pokerecomp path]
# `warnings` runs the host analyser. POKERECOMP and GODOT select the environment.
# A host class-index error may need an editor scan:
# godot --headless --editor --path /path/to/pokerecomp --quit
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WHAT="mods"
case "${1:-}" in
	mods|tools|all|warnings) WHAT="$1"; shift ;;
esac
HOST="${1:-${POKERECOMP:-$HERE/.references/pokerecomp}}"
if [ ! -d "$HOST" ]; then
	echo "no pokerecomp checkout at $HOST; pass one or set POKERECOMP" >&2
	exit 2
fi
for candidate in "${GODOT:-godot}" \
		/Applications/Godot.app/Contents/MacOS/Godot \
		"$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
	GODOT=""
	if command -v "$candidate" > /dev/null 2>&1; then
		GODOT="$candidate"
		break
	fi
done
if [ -z "$GODOT" ]; then
	echo "no Godot found; set GODOT to the binary" >&2
	exit 2
fi

if [ "$WHAT" = "warnings" ]; then
	# The mods are reached as `user://`, where they are installed; the tools have
	# no project path and are given as they sit.
	mods=()
	for mod in "$HERE"/mods/*/; do
		mods+=("user://mods/$(basename "$mod")")
	done
	exec "$GODOT" --headless --editor --path "$HOST" -- --warning-scan \
		"${mods[@]}" "$HERE/tools"
fi

scripts=()
if [ "$WHAT" != "tools" ]; then
	# `find` and not a glob: without `globstar` a glob reaches one directory down,
	# so anything nested deeper would be skipped in silence.
	while IFS= read -r found; do
		scripts+=("$found")
	done < <(find "$HERE/mods" -name '*.gd' | sort)
fi
if [ "$WHAT" != "mods" ]; then
	scripts+=("$HERE"/tools/*.gd)
fi

check_one() {
	local output
	output="$("$GODOT" --headless --path "$HOST" --check-only -s "$1" 2>&1 \
		| grep -v "^Godot Engine\|get_node\|^ *at:\|scene tree\|^$")"
	[ -z "$output" ] && return 0
	printf '%s\n%s\n' "${1#"$HERE"/}" "$output"
	return 1
}
export -f check_one
export GODOT HOST HERE

status=0
cores="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"
printf '%s\0' "${scripts[@]}" \
	| xargs -0 -n 1 -P "${JOBS:-$(((cores + 1) / 2))}" bash -c 'check_one "$0"' || status=1

python3 "$HERE/tools/bloat.py" "${scripts[@]}" || status=1
exit $status
