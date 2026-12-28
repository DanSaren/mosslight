# name: Guild banner
# hint: Your colours on a standard, with the folder and the branch
# order: 4
# look: {A}█ hero {B}█ ~/quests {E}█ main 
# look: {A}┃
__ml_face() {
  # a cloth: letters in the dark colour of the terminal on the colours of the style
  local f="\[\e[38;2;${ML_BG:-0;0;0}m\]" a="\[\e[48;2;${ML_A}m\]" b="\[\e[48;2;${ML_B}m\]" e="\[\e[48;2;${ML_E}m\]" n='\[\e[49m\]' fa="\[\e[22;38;2;${ML_A}m\]"
  PS1="\n\[\e[1m\]$f$a \u "
  if [ -n "$branch" ]; then PS1+="$fa$b$f \w ${X}$B$e\[\e[38;2;${ML_T}m\] $branch ${X}$E"; else PS1+="$fa$b$f \w ${X}$B"; fi
  PS1+="${took:+ ${D}$took}"; if [ $rc -eq 0 ]; then PS1+="\n${A}┃${X} "; else PS1+="\n${R}┃ $rc${X} "; fi
}
