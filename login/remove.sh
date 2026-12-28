#!/bin/bash
# Back to the text login on the first console (or the login screen there was before), from the next start of the computer. greetd itself stays installed.
[ "$EUID" -ne 0 ] || { echo "Run this as yourself; it asks for your password when needed."; exit 1; }
before=$(cat /var/lib/mosslight-login/before 2> /dev/null)
sudo systemctl disable greetd.service; sudo systemctl enable getty@tty1.service
[ -n "$before" ] && sudo systemctl enable "$before"
[ -e /etc/greetd/config.toml.before-mosslight ] && sudo mv /etc/greetd/config.toml.before-mosslight /etc/greetd/config.toml
sudo rm -f /etc/systemd/system/greetd.service.d/mosslight.conf /usr/local/share/wayland-sessions/mosslight.desktop
sudo rmdir /etc/systemd/system/greetd.service.d 2> /dev/null
sudo rm -rf /usr/local/share/mosslight /var/lib/mosslight-login; [ ! -d /run/systemd/system ] || sudo systemctl daemon-reload
echo "${before:-The text login} is back from the next start."
