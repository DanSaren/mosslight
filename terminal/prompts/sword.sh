# name: Sword
# hint: One short line, drawn for battle. It breaks when a command fails
# order: 3
# look: {A}quests {E}o{T}=|{S}====>
__ml_face() {
  PS1="${A}\W ${E}"; if [ $rc -eq 0 ]; then PS1+="o${T}=|${S}====>${X} "; else PS1+="o${T}=|${R}==/ ${E},${X} "; fi
}
