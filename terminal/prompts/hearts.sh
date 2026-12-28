# name: Hearts
# hint: A command that fails costs half a heart; one that works heals it. More hearts as you rise in level
# order: 2
# look: {R}♥ ♥ {E}♥  {A}~/quests {E}on {B}main
# look: {A}▶
__ml_face() {
  local i s=
  for ((i = 2; i <= __ml_most; i += 2)); do if [ $__ml_hp -ge $i ]; then s+="${R}♥ "; elif [ $__ml_hp -eq $((i - 1)) ]; then s+="${X}\[\e[2;38;2;${ML_R}m\]♥ ${X}"; else s+="${X}${E}♡ "; fi; done
  PS1="\n$s ${A}\w${branch:+ ${E}on ${B}$branch}${took:+ ${D}$took}"
  [ $__ml_hp -le 0 ] && PS1+="  ${S}✦ a spring spirit fills your hearts"
  if [ $rc -eq 0 ]; then PS1+="\n${A}▶${X} "; else PS1+="\n${R}▶ ${X}"; fi
}
