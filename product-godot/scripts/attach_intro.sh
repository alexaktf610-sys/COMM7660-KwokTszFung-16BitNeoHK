#!/bin/sh
# Copy the intro film (both encodes) next to the exported index.html.
#
# They are plain web assets, not Godot resources, so the exporter never sees them: without
# this step the deployed build boots straight into the game with no menu and no film.
set -e
root=$(dirname "$0")/..
out=${1:-$root/build/web}
# menu.html is the opening screen, referenced by shell.html as a sibling file.
for f in intro.mp4 intro.webm menu.html; do
    cp "$root/web/$f" "$out/$f"
done
echo "intro attached to $out"
