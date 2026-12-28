# step: Our own window manager, terminal and helpers
. "$ROOT/install/lib.sh"
native="$ROOT/native"; mkdir -p "$native"; bad=0
# build NAME CHECK-COMMAND PACKAGES FOLDER -- COMMAND: skips what was built from the same sources against the same packages
build() {
  local name=$1 pkgs=$2 dir=$3 now; shift 3
  now=$( { cat "$ROOT/$dir"/*; for p in $pkgs; do pacman -Q "$p"; done; } 2> /dev/null | sha256sum)
  if [ "$(cat "$native/.$name" 2> /dev/null)" = "$now" ] && [ -x "$native/$name" ]; then say "$name is up to date."; return; fi
  say "Building $name... (this can take a minute)"
  if "$@" 3>&1 > "$native/$name.log" 2>&1; then echo "$now" > "$native/.$name"; say "$name is built."; return; fi
  tail -5 "$native/$name.log" | sed 's/^/      /' >&2; bad=1; return 1
}
# what is used instead: the one built before, while it still runs, or else the stock one
kept() { "$native/$1" --version > /dev/null 2>&1 && echo "The one you had keeps working." || echo "The stock one is used, $2."; }
build scene "gcc" render make -B -C "$ROOT/render" || warn "The helpers did not build. Mosslight works without them, with a slower monitor. Log: $native/scene.log"
build realm "gcc" terminal/realm make -B -C "$ROOT/terminal/realm" || warn "The spells of the terminal did not build. It works without them. Log: $native/realm.log"
wlroots=$(pacman -Qq | grep '^wlroots')
build labwc "labwc $wlroots" compositor "$ROOT/compositor/build.sh" || warn "Our own window manager did not build. $(kept labwc "without window effects") Log: $native/labwc.log"
# so that windows stay smooth while programs are busy; a copy of the file does not keep this, so it is given every time
if [ -x "$native/labwc" ] && [ "$(getcap "$native/labwc" 2> /dev/null | grep -c cap_sys_nice)" = 0 ]; then
  sudo setcap cap_sys_nice=ep "$native/labwc" 2> /dev/null || say "Without sudo the window manager gets no priority over programs. It works all the same."
fi
build foot "foot fcft" terminal "$ROOT/terminal/build.sh" || warn "Our own terminal did not build. $(kept foot "without a scroll bar") Log: $native/foot.log"
exit 0
