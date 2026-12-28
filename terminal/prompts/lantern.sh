# name: Lantern
# hint: As quiet as a prompt can be
# order: 6
# look: {D}~/quests {A}●
__ml_face() { PS1="${D}\w ${took:+${E}$took }"; if [ $rc -eq 0 ]; then PS1+="${A}●${X} "; else PS1+="${R}●${X} "; fi; }
