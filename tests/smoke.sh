#!/bin/bash
# Starts the whole desktop without a screen, in a home folder of its own, and photographs it.
#   tests/smoke.sh [desktop|login] [PICTURE.png|.jpg] [STYLE] [WORLD]
# Fails when the interface does not load. Your own session, settings and login screen are not touched.
root=$(dirname "$(dirname "$(realpath "$0")")"); what=${1:-desktop}; pic=${2:-/tmp/mosslight-$what.png}; pic=$(realpath -m "$pic")
[[ $pic == *.jpg ]] && as=(-t jpeg -q 88)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/mosslight-smoke.XXXXXX"); mkdir -p "$tmp/run" "$tmp/state/looks/$(id -un)" "$tmp/.config/mosslight/labwc" "$tmp/.local/share/icons"; chmod 700 "$tmp/run"
cp -R ~/.local/share/icons/{Mosslight*,hicolor} "$tmp/.local/share/icons/" 2> /dev/null
printf '{"style": "%s", "world": "%s", "heroName": "Traveller", "nightTint": false, "welcomed": true}' "${3:-realms}" "${4:-forest}" > "$tmp/.config/mosslight/settings.json"
clean=(env -i "PATH=$PATH" "USER=$(id -un)" "HOME=$tmp" "XDG_RUNTIME_DIR=$tmp/run" LANG=C.UTF-8 "MOSSLIGHT_LOGIN_STATE=$tmp/state" WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 LIBSEAT_BACKEND=noop MOSSLIGHT_TEST=1)
draw=(WLR_RENDERER=pixman QT_QUICK_BACKEND=software QT_QPA_PLATFORM=wayland)
end() { kill -- "-$pid" 2> /dev/null; sleep 1; kill -9 -- "-$pid" 2> /dev/null; rm -rf "$tmp"; }
trap end EXIT
if [ "$what" = login ]; then
  # somebody has to answer when it says hello; a door that never opens is enough
  mkdir -p "$tmp/home"
  "${clean[@]}" "$root/bin/mosslight-look" publish
  setsid "${clean[@]}" MOSSLIGHT_LOGIN_HOME="$tmp/home" GREETD_SOCK="$tmp/none" "${draw[@]}" dbus-run-session -- "$root/login/start" > "$tmp/out.log" 2>&1 &
  pid=$!; up="$tmp/home/.up"; log="$tmp/home/login.log"
else
  setsid "${clean[@]}" MOSSLIGHT_RENDER=cpu "${draw[@]}" dbus-run-session -- "$root/bin/mosslight" > "$tmp/out.log" 2>&1 &
  pid=$!; up=; log="$tmp/.local/state/mosslight/session.log"
fi
ask() { "${clean[@]}" "${draw[@]}" "WAYLAND_DISPLAY=$(cd "$tmp/run" && ls -d wayland-? 2> /dev/null | head -1)" "$@"; }
qslog() { cat "$tmp"/run/quickshell/by-id/*/log.log 2> /dev/null; cat "$log" 2> /dev/null; }
for ((i = 0; i < 40; i++)); do
  sleep 1; kill -0 "$pid" 2> /dev/null || break
  if [ -n "$up" ]; then [ -e "$up" ] && ok=1; else qslog | grep -q 'Configuration Loaded' && ok=1; fi
  [ "$ok" = 1 ] && break
done
if [ "$ok" != 1 ]; then echo "The $what did not appear."; cat "$tmp/out.log"; qslog | tail -40; exit 1; fi
ask wlr-randr --output HEADLESS-1 --custom-mode 1920x1080 2> /dev/null
[ -z "$SMOKE_DO" ] || { sleep 4; ask sh -c "$SMOKE_DO"; }      # something to do before the picture is taken
sleep "${SMOKE_WAIT:-7}"; ask grim "${as[@]}" "$pic" && echo "The $what works. Picture: $pic"
bad=$(qslog | sed 's/\x1b\[[0-9;]*m//g' | grep -E 'ReferenceError|TypeError|is not a type|Failed to load|SyntaxError'); [ -z "$bad" ] || { echo "But it complained:"; echo "$bad" | sort | uniq -c | head; exit 1; }
[ -s "$pic" ]
