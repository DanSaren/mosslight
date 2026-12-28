# step: Packages, from the official Arch repositories
# required
. "$ROOT/install/lib.sh"
grep -qE '^SigLevel.*(Never|TrustAll|Optional )' /etc/pacman.conf && die "Package signature checks look disabled in /etc/pacman.conf; stopping."
mapfile -t all < <(packages); mapfile -t missing < <(pacman -T "${all[@]}")
if [ ${#missing[@]} -eq 0 ]; then say "All ${#all[@]} are here."; exit 0; fi
say "Missing: ${missing[*]}"
say "The whole system is updated along with this; Arch does not support installing onto an old one."
# --needed, and never without -u: a half-updated Arch breaks
if [ "$YES" = 1 ]; then sudo pacman -Syu --needed --noconfirm "${missing[@]}"; else sudo pacman -Syu --needed "${missing[@]}"; fi
