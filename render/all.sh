#!/bin/bash
# Paints the worlds again, and carves the pieces of the interface. Only needed after changing them: the results are in the
# repository. A world takes a few minutes.   render/all.sh [WORLD...]   without a name: everything
cd "$(dirname "$(realpath "$0")")"; make -s ../native/scene worlds || exit 1; export MOSS_THREADS=${MOSS_THREADS:-$(nproc)} MOSS_SCALE=${MOSS_SCALE:-1.25} MOSS_LOUD=1
[ $# -gt 0 ] || { ../bin/mosslight-style art; ../bin/mosslight-style icons; }
for w in ${*:-$(../native/worlds)}; do
  d=../shell/worlds/$w; mkdir -p "$d"; nice ../native/worlds "$w" 2048 1152 "$d" || { echo "failed: $w"; bad=1; continue; }
  # the small picture is taken in the light that suits it best: "best" in its world.json, or by day
  p=$(sed -n 's/.*"best": *"\([a-z]*\)".*/\1/p' "$d/world.json" 2> /dev/null); [ -e "$d/$p.jpg" ] || p=day
  ../native/scene fit "$d/$p.jpg" 384 216 "$d/thumb.jpg" rendered
done
exit "${bad:-0}"
