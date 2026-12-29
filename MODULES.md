# Adding to Mosslight

Nothing is registered in code. A folder (or file) in the right place exists; `bin/mosslight-index` finds it.
Built-in things live in `shell/`. **Yours go in `~/.config/mosslight/`**, with the same layout, and win over a
built-in one with the same id. After adding something: *Settings > Modules > Look again*, or log in again.
`mosslight-index --check` lists what was found and explains what is wrong with anything that was skipped.

    styles/<id>/style.json      how things are drawn       worlds/<id>/world.json    a place
    modules/<id>/module.json    a feature                  companions/<id>.json      somebody who lives there
    terminal/spells/<name>      a word for the terminal    terminal/prompts/<id>.sh  a prompt
    terminal/art/...            drawings made of letters   terminal/rc.d/<name>.sh   read by every new terminal
    shell/icons/<set>/x.png     an icon called "x"

New styles, worlds and companions show up at once; a new module makes the desktop start afresh by itself.

## A new style, no code
**The easy way:** *Style workshop* (Super+Shift+D, or Settings > Style). Pick a style, press *Make it mine*, and change its
name, colours, shapes, letters, taskbar and magic with sliders and switches. The whole desktop follows while you do.
It can pack a style into one file for somebody else, too.

By hand, it is a text file:

    mosslight-style new storm arcane      # copy "arcane" to ~/.config/mosslight/styles/storm
    nano ~/.config/mosslight/styles/storm/style.json
    mosslight-style art storm             # carve frames, buttons and jewels from the "art" colours

| key | meaning |
|---|---|
| `palette` | nine colours, or `"world"` to follow the world |
| `surface` | `art` (carved pictures), `round`, `block`, or a `.qml` file in the folder that draws surfaces itself |
| `art` | `metal iron stone button on gem gemOn wood`: colours of the carved pieces |
| `scene` | how the world is shown: `rendered` (as it was painted), `painted` (softer), `pixel` |
| `look` | for `round`: `opacity`, `gloss`, `line` (percent) and `lineWidth` |
| `font`, `titleFont`, `fontAdd`, `fonts` | faces, extra size, and font files in the folder to load |
| `magic` | window effect it prefers: an `id` from `shell/core/schools.json`, or `off` |
| `panel`, `window`, `orbs`, `ring`, `radius`, `icons`, `sounds`, `cursor` | taskbar, title bars and the rest; see the built-in ones |

## A new module

`module.json` says what it is; `Main.qml` is it. A complete example is in `examples/modules/dice`:
copy it to `~/.config/mosslight/modules/` to try it.

| `kind` | what `Main.qml` is |
|---|---|
| `app` | a `FloatingWindow` with `property var ctx`; call `App.closed(ctx)` when it hides. `ctx.arg` is what it was opened with. Or no window: `"main": ""` and `"run": ["program-in-bin", "args"]` |
| `overlay` | an item with `implicitWidth/Height`, shown by `App.toggle(id)`. `"place"`: `start end center full`; `"dim"` |
| `panel` | an item on the taskbar with `property var bar`. `property bool shown` hides it |
| `widget` | an item on the desktop; moving, resizing and remembering both is done for you. `"place": [x, y]` from 0 to 1. `"size": [w, h]` (and `"least"`) if it lays itself out in any room it gets; otherwise it is drawn larger or smaller as a whole. `"multi": true` allows several: `property string inst` then says which one this is, `property var host` can `more()` and `away()` |
| `hud`, `service` | anything that is simply always there |

Other keys: `name icon hint order group hidden multi` (several windows) `titles` (pattern of its window titles, for
the taskbar icon) `shortcut` (`"W-g"`: W Super, C Ctrl, A Alt, S Shift) and **`settings`**:

    { "k": "diceSides", "t": "Sides", "h": "a hint", "d": 20, "c": [[6, "d6"], [20, "d20"]] }

`k` name, `t` label, `d` default, and one of `b` switch, `n` slider `[min, max, step, unit]`, `c` choices, `x` text;
`"if"`: only shown when that switch is on. It is then `Config.s.diceSides` everywhere, saved, searchable, resettable,
and has a row in Settings (`settingsPage` puts it on an existing page).
A row with `"g": "Name"` starts a group of that name. For something people choose from a list that may grow, use
`Gallery` (search, filters, only draws what is in sight) and `Hero` (what is chosen now) as in
`shell/modules/settings/views/World.qml`; `App.properties(what)`, `App.reveal(path)` and `App.aboutMenu(id)` give a menu the usual
last entries; `Head`, `Heading`, `Plate`, `Choice` and `Hint` make a window look like the others.


### What you can use

    import qs.core    App      launch(id) toggle(id) menu(x, y, items) notify(t, b) zone(big, small) run([cmd]) fps
                      Config.s settings       Theme    accent text panel spell fs font titleFont ms pic(name)
                      Files    icon size hold paste     Journal  quests, xp, glints     Alerts, Pages, Registry
                      Hours    start(minutes, name)     Tales    expeditions, trinkets, garden, bounties
                      Friends  main here name(c)
    import qs.kit     Frame Surface Btn Field Slide Check Label Title Icon Slot Rule Scroll Menu MenuPopup HoverTip DragOut
                      ColorPick Spectrum Friend Burst Unveil Glide

Whatever scrolls gets a `Scroll { target: theList }` beside it: that is the bar and the mouse wheel in one (`Glide` is the wheel alone).

Two rules keep everything consistent and fast: **never ask which style is on** (use `Surface { role: "btn" }` and
`Theme.*`), and **never animate on your own timer** (multiply durations by `Theme.ms`, use `App.fps`).

Two traps: a property may not be called `left`, `top`, `x`, `z` or another name every item has already ("Cannot override
FINAL property"), and lists or maps in `Config.s` and `Journal.d` have to be replaced as a whole to be noticed.

## An add-on: a module with a repository of its own
A module that grows large, or changes more often than the desktop, can live by itself, as the
[Caravan](https://github.com/DanSaren/mosslight-caravan) does. The repository is the folder of the module, with `module.json` at its top.

    mosslight-addon get dice https://github.com/somebody/mosslight-dice     # into addons/dice
    mosslight-addon                                                         # which there are; "update", "check", "drop ID"

`mosslight-update` brings the newest release of each (a tag like `v1.2.0`, or the newest commit if there are none). Besides the module, it may have:

- `VERSION`, shown in Properties, and `"needs": "1.6.0"` in `module.json`, the oldest Mosslight it runs on. Where that is not there yet, the add-on stays as it was.
- `install.sh`, for what has to be done outside the folder. It runs after every update, so it should do nothing when nothing changed, and undo it all with `--remove`.

While you work on one, link it: `ln -s ~/my-addon ~/mosslight/addons/my-addon`. Linked ones are never touched. Those that come with every
Mosslight are listed in `install/addons.txt`. An add-on may use whatever a module may, listed above; Mosslight knows nothing about any of them.

## A new companion
**With pictures of your own:** a folder `~/.config/mosslight/companions/<id>/` with `companion.json` (copy one from
`shell/companions`) and `sheet.png`: 12 pictures beside each other in 6 rows, each 164 pixels wide and high, looking to the
right, with the ground 10 pixels above the lower edge. In this order: 20 walking, 10 standing, 20 sitting, 12 happy, 10 asleep.

**Sculpted like the others:** a function in `render/friends.h` (it says where head, neck and lantern are, and then the whole
wardrobe fits by itself), an entry in `FRIENDS`, a `.json` in `shell/companions`, and
`native/scene friend <id> none none none art/friends/<id>.png`. `MOSS_QUICK=5` draws only every fifth picture while you try.

In the `.json`: `gait` is `walk`, `hop` or `fly`; `speed` and all places count in units of 12.5 pixels; `loops` are seconds per
round; `lines` is what only this one says (`hello morning day evening night pet call quest rain glint focus busy`).

## A new world
A world is one folder, `worlds/<id>/`, with everything that belongs to it. Only the first file has to be there; the rest of the
desktop asks what a world has and what it is like, never which one it is.

| file | what for |
|---|---|
| `world.json` | `name`, `blurb`, `palette` (nine colours), `air` (what drifts by at `day` and `night`: `fly leaf petal seed spore ember bubble sand dust page spray snow`), `hours` when Journey visits (worlds that share an hour take turns by the day), `tags`, and if needed `outdoors: false`, `cold`, `dry`, `ground` (how far down companions walk, 0 to 1, usually .89) and `best` (the time of day for its small picture) |
| `day.jpg` | the picture. `dawn`, `dusk` and `night` too, if it has a sky; any size, PNG as well. Without one, a simple landscape is drawn in its colours |
| `day-front.png` | what stands in front of the companions, transparent elsewhere |
| `day.json` | its lamps, which glow softly: `{"lamps": [{"x": .42, "y": .65, "s": .09, "kind": 2, "c": [1, .7, .35]}]}` with `kind` 1 for fire, 2 for a steady light |
| `thumb.jpg` | small, for the gallery |
| `letters.txt` | how it looks in the terminal (see `terminal/art/README.md`); without it, a landscape that fits anywhere |
| `ambience.wav` | what it sounds like, going round |

**`tags`** say what kind of place it is, in single words: `cave cold ember ghost machine water` decide which fish live there,
`meadow road barrow stair star` where expeditions lead. A new feature that wants a certain kind of place should ask for a tag:
`Registry.scenery("cave")` in QML, `world_is("cave cold")` in the terminal's C, `$ML_TAGS` in a shell.

**Painted like ours:** a file `render/worlds/<id>.c` describes the shapes, light, sky and plants (`render/world.h` lists what
there is, `worlds/props.h` has houses, trees, lanterns, chests...), and `render/all.sh <id>` does the rest: it builds the place in
three dimensions and paints it with brush strokes, leaves, grass and ink, once for every time of the day.
`native/worlds <id> 640 360 /tmp dusk` gives a small one in seconds.

**Looks:** a style asks for `"scene": "rendered"`, `"painted"` (soft) or `"pixel"`. That is a filter over the picture, so every
world has every look. A new one is a function in `LOOKS` in `render/scene.c`.

## A new school of magic
`compositor/anim-effects.c`, `anim-spells.c` and `anim-schools.c`: an effect is a play in acts, `CAST` (the spell alone), `REVEAL` (the
window arrives), `LEAVE` and `AFTER`. Write the acts you want, draw its pictures in `make_art` (`anim_art.mote[]` are the
shapes of its sparks), add it to the table at the end of `anim-effects.c` and run `compositor/build.sh`. Then describe it
in `shell/core/schools.json` (name, icon, colour, spark): Settings, the taskbar and the sparks take it from there, and
Wild magic includes it by itself.

In the shell, `Burst { id: b }` with `b.go(12)` throws sparks, and `Unveil { }` uncovers what opens behind a line of light.

## Things for the terminal
**A spell without C:** any program or script in `~/.config/mosslight/terminal/spells/`, with a line `# hint: what it does`
near its top. Its name is the word you type, and it appears in the spellbook.

**A prompt:** `terminal/prompts/<id>.sh` (copy one). At its top `# name:`, `# hint:`, and `# look:` lines for the gallery in
Settings; then a bash function `__ml_face` that sets `PS1`. It may use `$rc` (what the last command ended with), `$branch`,
`$took`, `$__ml_hp` and `$__ml_most` (half hearts), and the colours `$A $B $E $D $T $R $S` (accent, second accent, edge, dim,
text, danger, magic; `$X` ends them). Start no programs in it: it runs before every line.

**A drawing:** `terminal/art/README.md` explains the files. That of a world lies in the world's own folder, as `letters.txt`.

**A spell in C:** a new file in `terminal/realm/`, nothing else:

    #include "realm.h"
    SPELL(wave, 240, "wave [NAME]", "Says hello") { canvas(30, 1); bold(1, 0, th.accent, "Hello, %s!", argc > 1 ? argv[1] : hero_name()); print_canvas(); return 0; }

and `make -C terminal/realm`. `realm.h` lists what there is: a canvas of coloured letters, worlds with light and weather,
the journal, keys. The number is the place in the book (100 road, 200 fire, 300 adventures, 400 desk). Three rules: names of files
and words from outside go through `clean()`; ask `motion()` before moving anything and stop when `typed()`; ambient things are
small and slow. Rewards go through the desktop, with `tell("reward", "5", "1", "why", NULL)`.

## Explaining a log message
Add a line to `modules/chronicle/known.json`: `match` (a pattern), `say`, `means`, `fix`, and optionally `level`.
From QML, `App.note("where", "error", "what happened")` writes to the Chronicle.

## Music
Put songs (flac, ogg, opus, mp3, wav) in `~/.config/mosslight/music`. The one that ships, "Lantern Waltz", is synthesised by `render/music.c`; its notes are at the bottom of that file.

## A new icon
Sculpt it in `render/icons-more.h` (one line, add it to `ICONS` in `icons.h`) and run `mosslight-style icons`, or put a square PNG in
`shell/icons/realm` and a 20 px one in `shell/icons/pixel`.
