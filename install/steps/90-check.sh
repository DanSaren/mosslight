# step: Looking everything over
. "$ROOT/install/lib.sh"
"$ROOT/bin/mosslight-index" --check || warn "Some parts of the desktop could not be read; see above."
[ "$UPDATE" = 1 ] && exit 0
a=$(timeout 30 arch-audit 2> /dev/null) && [ -n "$a" ] && say "Known open issues in installed packages, per the Arch security team:" && echo "$a" | sed 's/^/    /'
exit 0
