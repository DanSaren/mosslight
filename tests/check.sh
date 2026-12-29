#!/bin/bash
# Quick checks that need no screen: scripts parse, data files are valid, everything in shell/ is found.
cd "$(dirname "$(realpath "$0")")/.." || exit 1; bad=0
command -v python3 > /dev/null || { echo "These checks need python; ./install.sh brings it."; exit 1; }
no() { echo "NOT OK  $1"; bad=1; }
scripts=$(git ls-files 2> /dev/null | grep . || find . -type f | sed 's|^\./||')
for f in $scripts; do
  [ -f "$f" ] || continue
  case "$(head -c 40 "$f" | tr -d '\0' | head -1)" in
    '#!'*bash*) bash -n "$f" || no "$f"; sh+=("$f") ;;
    '#!'*sh) sh -n "$f" || no "$f"; sh+=("$f") ;;
    '#!'*python3*) python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$f" || no "$f" ;;
  esac
  case "$f" in *.json) python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "$f" 2> /dev/null || no "$f is not valid JSON" ;; esac
  case "$f" in bin/mosslight*|*.sh|login/start) [ -x "$f" ] || [ "$f" = install/lib.sh ] || [[ $f == install/steps/* || $f == terminal/prompts/* ]] || no "$f cannot be run (chmod +x)" ;; esac
  # read by the shell of the terminal, not run
  case "$f" in terminal/prompts/*.sh|bin/termrc) bash -n "$f" || no "$f" ;; esac
done
if command -v shellcheck > /dev/null; then shellcheck -S error "${sh[@]}" install/lib.sh || no "shellcheck"; fi
# a world that comes along has everything that belongs to one
for d in shell/worlds/*/; do for f in world.json thumb.jpg day.jpg day.json letters.txt ambience.wav; do [ -s "$d$f" ] || no "$d has no $f"; done; done
# the text of a file never goes through sudo's input: a password given there ends up in the file
g=$(grep -nE 'sudo [^|;&]*(<<|\btee\b)|(^|[^|])\| *sudo\b' "${sh[@]}" install/lib.sh | grep -v '^tests/check.sh:'); [ -z "$g" ] || { echo "$g"; no "files written through sudo's input; see put() in login/install.sh"; }
# add-ons: a name and an address each
while read -r id from more; do [[ $id =~ ^[a-z][a-z0-9-]*$ && $from == https://* && -z $more ]] || no "install/addons.txt: $id"; done < <(sed 's/#.*//' install/addons.txt | grep '[^ ]')
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
HOME=$tmp bin/mosslight-index --check 2> "$tmp/err" || no "mosslight-index"; [ -s "$tmp/err" ] && { cat "$tmp/err"; no "parts of the desktop were skipped"; }
if command -v pacman > /dev/null; then
  for p in $(sed 's/#.*//' install/packages/*.txt); do pacman -Sp "$p" > /dev/null 2>&1 || no "Arch has no package called $p"; done
fi
grep -q "^## $(cat VERSION)\b" CHANGELOG.md || no "CHANGELOG.md says nothing about $(cat VERSION)"
[ $bad = 0 ] && echo "All fine."; exit $bad
