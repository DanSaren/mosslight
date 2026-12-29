#!/bin/bash
# Takes Mosslight off this computer. Packages stay (other programs may use them), and so do your settings
# and quests unless you say otherwise.   ./uninstall.sh [--settings-too]
ROOT=$(dirname "$(realpath "$0")"); export ROOT
. "$ROOT/install/lib.sh"
[ "$EUID" -ne 0 ] || die "Run this as yourself, not as root; it asks for your password when needed."
if [ -d /usr/local/share/mosslight ]; then title "The login screen"; "$ROOT/login/remove.sh"; fi
for f in "$ROOT"/addons/*/install.sh; do [ -x "$f" ] && "$f" --remove; done      # what add-ons put outside this folder
title "Your home folder"
p=$(login_profile); [ -e "$p" ] && sed -i '/^# mosslight session/,+1d' "$p"
for c in mosslight mosslight-update mosslight-addon; do [ "$(readlink ~/.local/bin/$c)" = "$ROOT/bin/$c" ] && rm ~/.local/bin/$c; done
rm -rf ~/.local/share/icons/Mosslight{,Soft,Forged} ~/.local/share/icons/hicolor/scalable/apps/org.quickshell.svg ~/.local/share/themes/Mosslight ~/.cache/mosslight
cmp -s "$ROOT/audio/50-mosslight.conf" ~/.config/pipewire/pipewire.conf.d/50-mosslight.conf && rm ~/.config/pipewire/pipewire.conf.d/50-mosslight.conf
cmp -s "$ROOT/audio/60-web-apps.conf" ~/.config/pipewire/pipewire-pulse.conf.d/60-web-apps.conf && rm ~/.config/pipewire/pipewire-pulse.conf.d/60-web-apps.conf
if [ "$1" = --settings-too ]; then rm -rf ~/.config/mosslight ~/.local/share/mosslight ~/.local/state/mosslight; say "Settings and quests are gone too."
else say "Your settings and quests are still in ~/.config/mosslight and ~/.local/share/mosslight."; fi
rm -f "$TROUBLE"
say "The last piece is this folder: rm -rf \"$ROOT\""
say "The packages it used are listed in install/packages, should you want to remove some."
