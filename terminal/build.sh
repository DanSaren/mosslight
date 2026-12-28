#!/bin/bash
# Builds Mosslight's own foot: the stock terminal plus a scroll bar (scrollbar.c), drawings that survive a
# narrower window (artrow.h) and a size that is remembered (windowsize.c).
# Needs git, meson, ninja and tllist. The stock foot is used whenever this one cannot run.
set -e
here=$(dirname "$(realpath "$0")"); out="$here/../native/foot"
ver=${1:-$(ls "$here"/foot-*.patch | sed 's/.*foot-\(.*\)\.patch/\1/' | sort -V | tail -1)}
work=$(mktemp -d "${TMPDIR:-/tmp}/mosslight-foot.XXXXXX"); trap 'rm -rf -- "$work"' EXIT
# the source comes along (foot-VERSION.tar.gz, unchanged); a version that is not here is fetched from its project
if [ -e "$here/foot-$ver.tar.gz" ]; then mkdir "$work/src"; tar -C "$work/src" --strip-components=1 -xf "$here/foot-$ver.tar.gz"
else "$here/../install/fetch.sh" https://codeberg.org/dnkl/foot "$ver" "$work/src"; fi
cd "$work/src"; cp "$here"/*.[ch] .; GIT_CEILING_DIRECTORIES="$work" git apply "$here/foot-$ver.patch"
meson setup build --buildtype=release -Db_lto=true -Ddocs=disabled -Dtests=false -Dthemes=false -Dterminfo=disabled -Dwerror=false > /dev/null
nice ninja -C build foot; strip build/foot; ./build/foot --version; install -m755 build/foot "$out"; echo "Built $(realpath "$out")"
