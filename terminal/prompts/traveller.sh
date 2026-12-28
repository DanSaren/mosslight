# name: Traveller
# hint: Two lines and a road between them
# order: 1
# look: {E}╭─{A}◆ hero {E}in {B}~/quests {E}on {B}main {D}took 12s
# look: {E}╰─{A}❯
__ml_face() {
  PS1="\n${E}╭─${A}◆ \u ${E}in ${B}\w${branch:+ ${E}on ${B}$branch}${took:+ ${D}took $took}\n${E}╰─"
  if [ $rc -eq 0 ]; then PS1+="${A}❯${X} "; else PS1+="${R}$rc ❯${X} "; fi
}
