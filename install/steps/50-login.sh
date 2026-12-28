# step: The login screen
. "$ROOT/install/lib.sh"
if [ "$LOGIN" != yes ]; then say "Left as it is. To get it later: ./install.sh login"; exit 0; fi
"$ROOT/login/install.sh"
