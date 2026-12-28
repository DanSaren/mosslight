# step: Your home folder: cursors, commands, sound settings
. "$ROOT/install/lib.sh"
xdg-user-dirs-update
"$ROOT/make-cursors.py" || warn "The cursors could not be drawn."
mkdir -p ~/.local/bin ~/.config/pipewire/pipewire.conf.d
for c in mosslight mosslight-update; do ln -sfn "$ROOT/bin/$c" ~/.local/bin/$c; done
# steady sound: larger blocks. Yours stays if you changed it
conf=~/.config/pipewire/pipewire.conf.d/50-mosslight.conf
[ -e "$conf" ] || { cp "$ROOT/audio/50-mosslight.conf" "$conf"; systemctl --user try-restart pipewire wireplumber 2> /dev/null; }

p=$(login_profile)
if [ "$AUTOSTART" = yes ]; then
  line="if [ -z \"\$WAYLAND_DISPLAY\" ] && [ \"\$(tty)\" = /dev/tty1 ]; then \"$ROOT/bin/mosslight\"; fi"
  if ! grep -qsxF "$line" "$p"; then
    [ -e "$p" ] && [ ! -e "$p.before-mosslight" ] && cp "$p" "$p.before-mosslight"
    [ -e "$p" ] && sed -i '/^# mosslight session/,+1d' "$p"      # from a folder it no longer lives in
    printf '\n# mosslight session (delete these lines to stop autostart)\n%s\n' "$line" >> "$p"
  fi
  say "Mosslight starts when you log in on the first console."
elif grep -qs '^# mosslight session' "$p"; then sed -i '/^# mosslight session/,+1d' "$p"; say "Mosslight no longer starts by itself from the text login."; fi
exit 0
