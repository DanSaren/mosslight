# step: Your home folder: cursors, commands, sound settings
. "$ROOT/install/lib.sh"
xdg-user-dirs-update
"$ROOT/make-cursors.py" || warn "The cursors could not be drawn."
mkdir -p ~/.local/bin
for c in mosslight mosslight-update mosslight-addon; do ln -sfn "$ROOT/bin/$c" ~/.local/bin/$c; done
# sound settings. Yours stay if you changed them
sound() {  # FILE FOLDER SERVICE...: a file of audio/ goes to a folder of ~/.config/pipewire, and those services read it
  local to=~/.config/pipewire/$2/$1; [ -e "$to" ] && return
  mkdir -p "${to%/*}" && cp "$ROOT/audio/$1" "$to" && shift 2 && systemctl --user try-restart "$@" 2> /dev/null
}
sound 50-mosslight.conf pipewire.conf.d pipewire wireplumber
case "$(systemd-detect-virt)" in oracle|vmware) sound 60-web-apps.conf pipewire-pulse.conf.d pipewire-pulse ;; esac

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
