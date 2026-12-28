# Shared by install.sh, uninstall.sh and the steps. Not run by itself.
# shellcheck shell=bash
TROUBLE=${TROUBLE:-$(mktemp "${TMPDIR:-/tmp}/mosslight-trouble.XXXXXX")}; export TROUBLE
if [ -t 1 ]; then _b=$'\e[1;33m' _w=$'\e[1;31m' _n=$'\e[0m'; else _b='' _w='' _n=''; fi
title() { printf '\n%s* %s%s\n' "$_b" "$1" "$_n"; }
say() { printf '  %s\n' "$1"; }
warn() { printf '  %s! %s%s\n' "$_w" "$1" "$_n" >&2; echo "$1" >> "$TROUBLE"; }   # said again at the end
die() { printf '\n%s%s%s\n' "$_w" "$1" "$_n" >&2; exit 1; }
troubles() { [ -s "$TROUBLE" ] && { say "Everything else is in place, but:"; sed 's/^/    - /' "$TROUBLE"; }; rm -f "$TROUBLE"; }

# ask QUESTION: prints yes or no. Yes when nobody can answer
ask() {
  local a=
  if [ "$YES" != 1 ] && { : < /dev/tty; } 2> /dev/null; then read -rp "$1 [Y/n] " a < /dev/tty; fi
  [[ $a =~ ^[Nn] ]] && echo no || echo yes
}

# asks for the password once and keeps it fresh while the slow parts run
keep_sudo() {
  sudo -v || die "Without sudo nothing can be installed."
  ( while sleep 50 && kill -0 $$ 2> /dev/null; do sudo -n -v 2> /dev/null || exit; done ) &
  KEEPER=$!; trap 'kill $KEEPER 2> /dev/null; rm -f "$TROUBLE"' EXIT
}

step_name() { basename "$1" .sh | sed 's/^[0-9]*-//'; }
step_about() { sed -n 's/^# step: //p' "$1" | head -1; }
step_file() { local f; for f in "$ROOT"/install/steps/*.sh; do [ "$(step_name "$f")" = "$1" ] && { echo "$f"; return; }; done; return 1; }
list_steps() { local f; for f in "$ROOT"/install/steps/*.sh; do printf '%-10s %s\n' "$(step_name "$f")" "$(step_about "$f")"; done; }

# packages [LIST...]: the names in install/packages/LIST.txt, or in all of them
packages() {
  local l; [ $# -gt 0 ] || set -- "$ROOT"/install/packages/*.txt
  for l; do [ -e "$l" ] || l="$ROOT/install/packages/$l.txt"; sed 's/#.*//' "$l"; done | tr -s ' \t' '\n' | grep . | sort -u
}

# the file the login shell reads
login_profile() { case "${SHELL##*/}" in zsh) echo "${ZDOTDIR:-$HOME}/.zprofile" ;; *) echo "$HOME/.bash_profile" ;; esac; }
