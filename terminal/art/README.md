# Drawings made of letters
Each file is plain text. Yours go in `~/.config/mosslight/terminal/art/`, with the same folders, and win over these.
What stands in a world is `letters.txt` in the folder of that world (`shell/worlds/<id>`, or `~/.config/mosslight/worlds/<id>`).

    # key: value                     what holds for the whole file
    --- name                         a drawing begins
      /\_/\     ¦  oooo              letters, then after "¦" the colour of each letter

- **Colours** are one letter each: `r`ed `o`range `y`ellow `g`reen `b`lue `v`iolet `w`hite `n`ut `m`ud `s`tone `z`inc `c`yan `p`ink
  dar`e` green `l`ime `i`ndigo `t`an, and `k` nearly black. Capitals follow the style: `A`ccent, `B` second accent, `E`dge, `D`im, `T`ext,
  dange`R`, `S`pell.
- `# 1: #ffcf6a glow` gives a digit a colour of your own; with `glow` it gives light, and what stands near is lit by it.
- `# paint: |=n o=1` is what a letter gets where the mask says nothing, `# ink: g` what everything else gets.
- A space lets through what is behind; `␣` does not.

| folder | drawings in a file |
|---|---|
| `letters.txt` in the folder of a world | `landmark...` (one of them is chosen, at most 9 lines), `hang...` from above, `sky...` in the air, anything else stands around |
| `friends/<id>` | `awake`, `happy`, `asleep`, looking to the right |
| `heroes/<calling>` | `portrait` |
| `things/` | the chest, the fish, the people of the dungeon, and `anywhere`: what a world without `letters.txt` looks like |

A world also has `ground` (its letters) and `soil` (their colour, and the earth's), `far` (two rows of hills) and `far-high` (0 to 1),
`air` and `air-night` (`fly leaf petal seed spore ember bubble sand dust page spray snow`), `night dawn day dusk` (the sky, above and at the
horizon), or `inside` and `ambient` (red, green, blue) for places without a sky. `native/realm greet 5` shows the world you are in,
composed the same way each time; `tests/terminal.py` finds masks that are too long.
