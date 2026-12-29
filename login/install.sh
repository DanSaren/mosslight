#!/bin/bash
# Puts Mosslight's login screen in front of the desktop, from the next start of the computer.
# Run it again after changing the shell, styles or worlds: the login screen works from its own copy, owned by root,
# so that nothing that can write to your files can listen in on your password, and a mistake there never locks you out.
#   login/install.sh             login/install.sh --no-enable   (only copy, do not switch it on)
#   login/remove.sh              back to the text login
set -e
[ "$EUID" -ne 0 ] || { echo "Run this as yourself; it asks for your password when needed."; exit 1; }
root=$(dirname "$(dirname "$(realpath "$0")")"); me=$(id -un); to=/usr/local/share/mosslight; state=/var/lib/mosslight-login
pacman -T greetd > /dev/null || sudo pacman -S --needed --noconfirm greetd
[ -x "$root/native/scene" ] || make -s -C "$root/render"

# put FILE: what comes in becomes FILE, owned by root. Never through sudo's own input: whatever answers its question for
# the password there would end up in the file, and these files decide whether the computer can start.
put() { cat > "$tmp/put"; sudo install -m644 -o root -g root "$tmp/put" "$1" < /dev/null; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

echo "Copying..."
sudo rm -rf "$to.new"; sudo mkdir -p "$to.new/native" "$to.new/cursors"
sudo cp -r "$root"/{shell,art,fonts,bin,login} "$to.new/"; sudo cp "$root/native/scene" "$to.new/native/"
for c in ~/.local/share/icons/Mosslight*; do [ -d "$c/cursors" ] && sudo cp -rL "$c" "$to.new/cursors/"; done
sudo find "$to.new" -name __pycache__ -prune -exec rm -rf {} +
sudo chown -R root:root "$to.new"; sudo chmod -R u=rwX,go=rX "$to.new"
[ -d "$to" ] && sudo mv "$to" "$to.old"; sudo mv "$to.new" "$to"; sudo rm -rf "$to.old"

sudo install -d -m755 "$state" "$state/looks"
sudo install -d -m755 -o "$me" "$state/looks/$me"
sudo install -d -m700 -o greeter -g greeter "$state/home"
"$root/bin/mosslight-look" publish

sudo mkdir -p /usr/local/share/wayland-sessions /etc/systemd/system/greetd.service.d
put /usr/local/share/wayland-sessions/mosslight.desktop <<A
[Desktop Entry]
Name=Mosslight
Comment=The RPG desktop
Exec="$root/bin/mosslight"
Type=Application
DesktopNames=labwc;wlroots
A
[ -e /etc/greetd/config.toml.before-mosslight ] || sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.before-mosslight
put /etc/greetd/config.toml <<A
# Written by $root/login/install.sh. The original is beside this file.
[terminal]
vt = 1

[default_session]
command = "$to/login/start"
user = "greeter"
A
# should greetd itself ever give up, the ordinary text login takes the first console again
put /etc/systemd/system/greetd.service.d/mosslight.conf <<A
[Unit]
OnFailure=getty@tty1.service
A
[ ! -d /run/systemd/system ] || sudo systemctl daemon-reload
sudo -u greeter env HOME="$state/home" "$to/bin/mosslight-look" collect || { echo "The login screen cannot read its files; not switching it on."; exit 1; }
# a login screen that cannot start must never be what the computer starts with
"$root/login/check.sh" || { "$root/login/remove.sh"; echo "The login screen was not set up right, so it is switched off."; exit 1; }
if [ "$1" != --no-enable ]; then
  # another login screen (sddm, gdm, ...) steps aside; login/remove.sh brings it back
  other=$(basename "$(readlink /etc/systemd/system/display-manager.service || true)")
  if [ -n "$other" ] && [ "$other" != greetd.service ]; then echo "$other" | put "$state/before"; sudo systemctl disable "$other"; fi
  sudo systemctl enable greetd.service
  [ "$(systemctl get-default)" = graphical.target ] || sudo systemctl set-default graphical.target
  echo; echo "Done. You will see it the next time the computer starts."
fi
echo "If it ever misbehaves: Ctrl + Alt + F2 gives a text console; log in there and run $root/login/remove.sh"
