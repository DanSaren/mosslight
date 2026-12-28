#!/bin/bash
# Fetches the newest release of Mosslight and installs it:
#   curl -fsSL https://raw.githubusercontent.com/DanSaren/mosslight/main/get.sh | bash
# With options for install.sh:   ... | bash -s -- --yes
# MOSSLIGHT_DIR chooses the folder (~/mosslight), MOSSLIGHT_VERSION a release (v1.0.0) or a branch (main).
main() {
  set -e
  local repo=${MOSSLIGHT_REPO:-https://github.com/DanSaren/mosslight} dir=${MOSSLIGHT_DIR:-$HOME/mosslight} v=$MOSSLIGHT_VERSION
  stop() { echo "$1" >&2; exit 1; }
  command -v pacman > /dev/null || stop "Mosslight is made for Arch Linux; there is no pacman here."
  [ "$EUID" -ne 0 ] || stop "Run this as an ordinary user that may use sudo, not as root."
  command -v sudo > /dev/null || stop "Mosslight needs sudo. As root: pacman -S sudo, then allow your user to use it (visudo)."
  if [ -d "$dir/.git" ]; then echo "Mosslight is in $dir already; bringing it up to date."; exec "$dir/bin/mosslight-update"; fi
  [ -z "$(ls -A "$dir" 2> /dev/null)" ] || stop "$dir exists and holds something else. Move it, or choose another folder with MOSSLIGHT_DIR."
  if [ -r /dev/tty ] && { : < /dev/tty; } 2> /dev/null; then exec < /dev/tty; fi   # questions go to you, not to curl
  local yes=(); [[ " $* " =~ " --yes "|" -y " ]] && yes=(--noconfirm)
  command -v git > /dev/null || sudo pacman -Syu --needed "${yes[@]}" git
  [ -n "$v" ] || v=$(git ls-remote --tags --refs "$repo" 'v*' | sed 's|.*refs/tags/||' | grep -E '^v[0-9]+(\.[0-9]+)*$' | sort -V | tail -1)
  [ -n "$v" ] || stop "Could not find a release at $repo."
  echo "Fetching Mosslight $v into $dir (about 60 MB)"
  git -c advice.detachedHead=false clone --progress --depth 1 -b "$v" "$repo" "$dir"
  exec "$dir/install.sh" "$@"
}
main "$@"   # at the very end, so that half a download does nothing
