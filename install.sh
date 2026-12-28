#!/bin/bash
# Installs Mosslight on Arch Linux, or brings an installed one up to date. Safe to run again at any time.
#   ./install.sh                  everything, asking two questions first
#   ./install.sh --yes            everything, asking nothing
#   ./install.sh build login      only these steps
#   ./install.sh --list           what the steps are
# Options: --login / --no-login          Mosslight's login screen, or the text login you have
#          --autostart / --no-autostart  start Mosslight when you log in on the first console
#          --update                      keep what was chosen before, and ask nothing (mosslight-update uses this)
# Every file in install/steps is a step, run in order of its number; every file in install/packages is a list of packages.
ROOT=$(dirname "$(realpath "$0")"); export ROOT
. "$ROOT/install/lib.sh"

only=()
while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) YES=1 ;;
    --update) UPDATE=1; YES=1 ;;
    --login) LOGIN=yes ;;            --no-login) LOGIN=no ;;
    --autostart) AUTOSTART=yes ;;    --no-autostart) AUTOSTART=no ;;
    -l|--list) list_steps; exit ;;
    -h|--help) sed -n '2,/^ROOT=/{/^ROOT=/!s/^# \{0,1\}//p}' "$0"; exit ;;
    -*) die "There is no option $1. See ./install.sh --help" ;;
    *) step_file "$1" > /dev/null || die "There is no step called $1. See ./install.sh --list"; only+=("$1") ;;
  esac
  shift
done

[ "$EUID" -ne 0 ] || die "Run this as yourself, not as root; it asks for your password when needed."
command -v pacman > /dev/null || die "Mosslight is made for Arch Linux; there is no pacman here."
command -v sudo > /dev/null || die "Mosslight needs sudo. As root: pacman -S sudo, then allow your user to use it (visudo)."

wanted() { [ ${#only[@]} -eq 0 ] || [[ " ${only[*]} " == *" $1 "* ]]; }

# all questions come first, so that the rest can run by itself
if wanted login && [ -z "$LOGIN" ]; then
  if [ "$UPDATE" = 1 ]; then LOGIN=$([ -d /usr/local/share/mosslight ] && echo yes || echo no)
  elif [ ${#only[@]} -gt 0 ]; then LOGIN=yes
  else LOGIN=$(ask "Use Mosslight's own login screen?"); fi
fi
if wanted home && [ -z "$AUTOSTART" ]; then
  if grep -qs 'mosslight session' "$(login_profile)"; then AUTOSTART=yes
  elif [ "$UPDATE" = 1 ]; then AUTOSTART=no
  else AUTOSTART=$(ask "Start Mosslight when you log in on the first text console too?"); fi
fi
export YES UPDATE LOGIN AUTOSTART

title "Mosslight $(cat "$ROOT/VERSION")"
keep_sudo
for f in "$ROOT"/install/steps/*.sh; do
  name=$(step_name "$f"); wanted "$name" || continue
  title "$(step_about "$f")"
  if ! bash "$f"; then
    grep -q '^# required' "$f" && die "The step \"$name\" failed, and nothing works without it. Run ./install.sh again once it is solved."
    warn "The step \"$name\" did not finish. Try it again with: ./install.sh $name"
  fi
done

title "Ready"
troubles
# a desktop that is running notices new files the first time, and loads them the second time
if [ "$UPDATE" = 1 ]; then touch "$ROOT/shell/shell.qml"; say "Log out and in again to see all of the new version."
elif [ ${#only[@]} -eq 0 ]; then
  [ "$LOGIN" = yes ] && say "Restart the computer: the login screen is waiting." || say "Restart the computer and log in on the first console."
  say "To start it right now from a text console: $ROOT/bin/mosslight"
  say "Newer versions later: mosslight-update"
fi
