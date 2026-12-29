# step: Add-ons, each from a repository of its own
. "$ROOT/install/lib.sh"
"$ROOT/bin/mosslight-addon" update || warn "An add-on could not be fetched. Mosslight works without it; try again with: mosslight-update"
exit 0
