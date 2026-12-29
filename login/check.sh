#!/bin/bash
# Can the computer start with this login screen? Reads the files that decide it, changes nothing, needs no password.
# Says what is wrong, and fails then.
to=/usr/local/share/mosslight; bad=0
no() { echo "NOT OK  $1" >&2; bad=1; }
python3 -I - "$to/login/start" 2> /dev/null <<'P' || no "/etc/greetd/config.toml would not start the login screen"
import sys, tomllib
c = tomllib.load(open("/etc/greetd/config.toml", "rb"))
s = c["default_session"]
sys.exit(not (c["terminal"]["vt"] == 1 and s["command"] == sys.argv[1] and s["user"] == "greeter"))
P
[ -x "$to/login/start" ] && bash -n "$to/login/start" || no "$to/login/start cannot run"
getent passwd greeter > /dev/null || no "there is no user called greeter"
# the way out when greetd gives up; a line outside of a section is ignored by systemd, so the section counts too
[ "$(cat /etc/systemd/system/greetd.service.d/mosslight.conf 2> /dev/null)" = $'[Unit]\nOnFailure=getty@tty1.service' ] || no "no text login when greetd gives up"
entry=/usr/local/share/wayland-sessions/mosslight.desktop
desk=$(sed -n 's/^Exec="\(.*\)"$/\1/p' "$entry" 2> /dev/null)
[ "$(head -1 "$entry" 2> /dev/null)" = "[Desktop Entry]" ] && [ -n "$desk" ] && [ -x "$desk" ] || no "$entry does not lead to the desktop"
[ $bad = 0 ] && echo "The login screen is set up as it should be."; exit $bad
