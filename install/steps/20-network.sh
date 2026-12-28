# step: The network
. "$ROOT/install/lib.sh"
on() { systemctl is-enabled -q "$1" 2> /dev/null; }
if on NetworkManager; then say "NetworkManager is on already."; exit 0; fi
for s in systemd-networkd iwd dhcpcd connman netctl-auto; do
  # two of them at once fight over the connection, so what works now is left alone
  if on $s; then
    say "Your network is run by $s, and stays that way. Mosslight's network menu needs NetworkManager; to change over:"
    say "  sudo systemctl disable --now $s && sudo systemctl enable --now NetworkManager"
    exit 0
  fi
done
sudo systemctl enable NetworkManager && say "NetworkManager starts with the computer from now on."
[ ! -d /run/systemd/system ] || systemctl is-active -q NetworkManager || sudo systemctl start NetworkManager
