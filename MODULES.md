# Adding to Mosslight

Nothing is registered in code. A folder (or file) in the right place exists; `bin/mosslight-index` finds it.
Built-in things live in `shell/`. **Yours go in `~/.config/mosslight/`**, with the same layout, and win over a
built-in one with the same id. After adding something: *Settings > Modules > Look again*, or log in again.
`mosslight-index --check` lists what was found and explains what is wrong with anything that was skipped.

    styles/<id>/style.json      how things are drawn       worlds/<id>.json          a place
    modules/<id>/module.json    a feature                  shell/icons/<set>/x.png   an icon called "x"

## A new style, no code

    mosslight-style new storm arcane      # copy "arcane" to ~/.config/mosslight/styles/storm
    nano ~/.config/mosslight/styles/storm/style.json
    mosslight-style art storm             # carve frames, buttons and jewels from the "art" colours

| key | meaning |
|---|---|
| `palette` | nine colours, or `"world"` to follow the world |
| `surface` | `art` (carved pictures), `round`, `block`, or a `.qml` file in the folder that draws surfaces itself |
| `art` | `metal iron stone button on gem gemOn wood`: colours of the carved pieces |
| `scene` | `rendered` (3D pictures), `painted`, `pixel` |
| `font`, `titleFont`, `fontAdd`, `fonts` | faces, extra size, and font files in the folder to load |
| `magic` | window effect it prefers: `arcane fire frost scroll gentle off` |
| `panel`, `window`, `orbs`, `ring`, `radius`, `icons`, `sounds`, `cursor` | taskbar, title bars and the rest; see the built-in ones |

## A new module

`module.json` says what it is; `Main.qml` is it. A complete example is in `examples/modules/dice`:
copy it to `~/.config/mosslight/modules/` to try it.

| `kind` | what `Main.qml` is |
|---|---|
| `app` | a `FloatingWindow` with `property var ctx`; call `App.closed(ctx)` when it hides. `ctx.arg` is what it was opened with. Or no window: `"main": ""` and `"run": ["program-in-bin", "args"]` |
| `overlay` | an item with `implicitWidth/Height`, shown by `App.toggle(id)`. `"place"`: `start end center full`; `"dim"` |
| `panel` | an item on the taskbar with `property var bar`. `property bool shown` hides it |
| `widget` | an item on the desktop; dragging and remembering its place is done for you. `"place": [x, y]` from 0 to 1 |
| `hud`, `service` | anything that is simply always there |

Other keys: `name icon hint order group hidden multi` (several windows) `titles` (pattern of its window titles, for
the taskbar icon) `shortcut` (`"W-g"`: W Super, C Ctrl, A Alt, S Shift) and **`settings`**:

    { "k": "diceSides", "t": "Sides", "h": "a hint", "d": 20, "c": [[6, "d6"], [20, "d20"]] }

`k` name, `t` label, `d` default, and one of `b` switch, `n` slider `[min, max, step, unit]`, `c` choices, `x` text;
`"if"`: only shown when that switch is on. It is then `Config.s.diceSides` everywhere, saved, searchable, resettable,
and has a row in Settings (`settingsPage` puts it on an existing page).

### What you can use

    import qs.core    App      launch(id) toggle(id) menu(x, y, items) notify(t, b) zone(big, small) run([cmd]) fps
                      Config.s settings       Theme    accent text panel spell fs font titleFont ms pic(name)
                      Files    icon size hold paste     Journal  quests, xp, glints     Alerts, Pages, Registry
    import qs.kit     Frame Surface Btn Field Slide Check Label Title Icon Slot Rule Scroll Menu MenuPopup HoverTip DragOut

Two rules keep everything consistent and fast: **never ask which style is on** (use `Surface { role: "btn" }` and
`Theme.*`), and **never animate on your own timer** (multiply durations by `Theme.ms`, use `App.fps`).

## A new world
`worlds/<id>.json` (copy one) needs `name` and `palette`. For the 3D style add `art/scenes/<id>-day-bg.png` and
`.json`; without them the scene falls back to its colours. `air` picks what drifts by, `hours` when Journey visits.

## A new school of magic
`compositor/anim-effects.c` and `anim-spells.c`: an effect is a play in acts, `CAST` (the spell alone), `REVEAL` (the
window arrives), `LEAVE` and `AFTER`. Write the acts you want, draw its pictures in `make_art` (`anim_art.mote[]` are the
shapes of its sparks), add it to the table at the end of `anim-effects.c` and run `compositor/build.sh`. Then describe it
in `shell/core/schools.json` (name, icon, colour, spark): Settings, the taskbar and the sparks take it from there, and
Wild magic includes it by itself.

In the shell, `Burst { id: b }` with `b.go(12)` throws sparks, and `Unveil { }` uncovers what opens behind a line of light.

## Explaining a log message
Add a line to `modules/chronicle/known.json`: `match` (a pattern), `say`, `means`, `fix`, and optionally `level`.
From QML, `App.note("where", "error", "what happened")` writes to the Chronicle.

## Music
Put songs (flac, ogg, opus, mp3, wav) in `~/.config/mosslight/music`. The one that ships, "Lantern Waltz", is synthesised by `render/music.c`; its notes are at the bottom of that file.

## A new icon
Sculpt it in `render/icons.h` (one line, add it to `ICONS`) and run `mosslight-style icons`, or put a square PNG in
`shell/icons/realm` and a 20 px one in `shell/icons/pixel`.
