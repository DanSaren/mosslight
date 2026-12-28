# name: Wizard's hand
# hint: The folder in runic brackets, and a spark in the colour of your magic
# order: 5
# look: {S}⟦ {T}~/quests {S}⟧ {D}main {S}✦
__ml_face() {
  PS1="\n${S}⟦ ${T}\w ${S}⟧${branch:+ ${D}$branch}${took:+ ${E}$took}"
  if [ $rc -eq 0 ]; then PS1+=" ${S}✦${X} "; else PS1+=" ${R}✗ $rc${X} "; fi
}
