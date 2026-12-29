# Mosslight
A storybook RPG desktop for Arch Linux, with a login screen to match.

![The start menu, in the Frostglass citadel style and the world of Ravenmoor](docs/frost.jpg)

| | |
|---|---|
| ![Sending a companion on an expedition: Ember throne, Ironmarch Hold](docs/ember.jpg) | ![Choosing a school of magic: Arcane sanctum, the Stone Circle](docs/arcane.jpg) |
| *Expeditions, in Ember throne* | *Schools of magic, in Arcane sanctum* |
| ![The Sanctum, with quick switches and messages: Old realms, Frosthollow](docs/realms.jpg) | ![The login screen](docs/login.jpg) |
| *The Sanctum, in Old realms* | *The login screen* |

![Six of the fifteen worlds: a dragon's hoard, a sunken temple, an oasis, an underground station, banded hills and a library](docs/places.jpg)

**Twelve styles** (Super+S), from carved gold and obsidian to a bright chapel, clear glass and retro pixels, and a **style workshop** (Super+Shift+D) to design your own with sliders. **Fifteen painted worlds**, from a dragon's hoard to a harbour at dusk. **Twelve schools of magic** for windows: fire, frost, storm, tide, void, clockwork and more. **Seven companions** who live on the desktop, go on expeditions and bring things home. Widgets, quests, bounties, a tavern with three games; and for the working day a file manager, a task manager, timers and alarms, an overview of all windows, a calculator and a good deal more. A **terminal full of spells**, drawn in letters: a campfire, a daily chest, a lake to fish in and a dungeon to go down into. Right-click any program or file for its **properties**, its place on the disk and its path. **Super+/** shows every shortcut.

| | |
|---|---|
| ![Every world in a gallery that can be searched and filtered: Sunken court, Skyreach Isles](docs/worlds.jpg) | ![The properties of a program, and its menu: Verdant court, Gullwick Harbour](docs/properties.jpg) |
| *The gallery of worlds, in Sunken court* | *Menus and Properties, in Verdant court* |
| ![The style workshop, with sliders for every colour](docs/workshop.jpg) | ![Widgets and companions in Glowcap Hollow](docs/widgets.jpg) |
| *The style workshop, in Cogspire* | *Widgets and companions in Glowcap Hollow* |

## The Caravan
![A trader's wagon at dusk, and programs to install below it](docs/caravan.jpg)

A trader's wagon with good programs and terminal tools. Every ware says why it is there and what to know before you take it. One click installs, one opens, two remove, and everything comes from Arch's own signed repositories. It lives in [a repository of its own](https://github.com/DanSaren/mosslight-caravan), and gets newer without the desktop having to.

## The terminal
| | |
|---|---|
| ![A new terminal: the forest at night, drawn in letters, and a prompt with hearts](docs/terminal.jpg) | ![The first room of a dungeon, with its map](docs/delve.jpg) |
| *A greeting that is different every time, and lit by its lamps* | *`delve`: three floors, keys, loot and lords who say what they will do* |
| ![Sitting by the fire with a companion](docs/camp.jpg) | ![Fishing in water that mirrors the harbour](docs/fishing.jpg) |
| *`camp 25`: a fire to work by* | *`fishing`: no hurry* |

Type **`spells`** for the book of all of them. Some are for the working day:

| | |
|---|---|
| `cast make` | runs something long behind a casting bar that remembers how long it took last time; shows what was said if it fails |
| `warp moss` | back to a folder you were in, by a part of its name; `warp` alone shows a list |
| `loot`, `inspect FILE`, `map` | what takes the room in a folder, what a file is, and the folder as a dungeon |
| `quest`, `quest done 2` | the quests of the desktop |
| `hero` | your character, and what the computer is made of |
| `chest`, `camp`, `say`, `delve`, `fishing` | not for the working day. What you find is yours on the desktop too |

A misspelled command gets a suggestion, a long one calls you when it is done and you are looking elsewhere, and new folders are discoveries. Six prompts (one counts your failures in hearts) and all switches are in *Settings > Terminal*. A key always cuts an animation short, and what you type meanwhile is not lost.

## Install
On Arch Linux, as an ordinary user that may use `sudo`:

    curl -fsSL https://raw.githubusercontent.com/DanSaren/mosslight/main/get.sh | bash

It fetches the newest [release](https://github.com/DanSaren/mosslight/releases) into `~/mosslight`, asks two questions, installs the packages it needs, builds its own window manager and terminal, and sets up the login screen. Then restart the computer.

Rather look first? This does the same:

    git clone https://github.com/DanSaren/mosslight ~/mosslight
    ~/mosslight/install.sh

**On a brand-new Arch:** in `archinstall`, choose the *Minimal* profile, add a user with sudo, and choose *NetworkManager* for the network. Restart, log in as that user, and run the line above. Nothing else has to be prepared.

Applications such as a web browser are not included. The **Caravan** in the start menu has the good ones, each with one click; whatever you install with `pacman` appears in the start menu as well.

`install.sh --help` shows the options: `--yes` asks nothing, `--no-login` keeps your login screen, and a step's name runs only that step.

## Update

    mosslight-update

That gets the newest release and rebuilds only what changed. It never touches your settings or anything in `~/.config/mosslight`. It brings [add-ons](MODULES.md) such as the Caravan up to date as well. `mosslight-update --check` only looks, `mosslight-update v1.0.0` goes to exactly that version. A copy you cloned yourself follows its branch instead of the releases.

**Taking your desktop along** to another computer: copy `~/.config/mosslight/settings.json`, any `styles`, `worlds`, `modules`, `companions` and `music` folders beside it, and `~/.local/share/mosslight/journal.json` (quests, levels and notes). A single style travels as one file: *Style workshop > Pack it*.

## Uninstall

    ~/mosslight/uninstall.sh

The login screen you had before comes back. Settings stay unless you add `--settings-too`.

## Make it yours
**To add a style, world, feature, icon or effect, read [MODULES.md](MODULES.md).** Everything is a folder that is found by itself. Your own things go in `~/.config/mosslight`; what everybody should have goes in this repository.

## Where things are
- `bin/mosslight` starts the desktop, and the other programs in `bin/` are its helpers (`mosslight-props` finds what Properties shows, `mosslight-fs` works on files); `install.sh` runs the steps in `install/steps`; the packages they need are listed in `install/packages`.
- `shell/` is the interface (Quickshell/QML): `core/` shared state, `kit/` building blocks, `scene/` the background, `desktop/` icons and widgets, `panel/` the taskbar, `overlay/` menu hosts, `modules/` every feature, `styles/`, `worlds/`, `companions/`, `icons/`.
- `compositor/` is our labwc: the stock one plus `anim.c` (animation engine), `anim-effects.c`, `anim-spells.c` and `anim-schools.c` (the looks), `ctl.c` (window commands and thumbnails). `build.sh` fetches the matching labwc source and builds `native/labwc`. **The stock labwc is used automatically if ours cannot run**; `MOSSLIGHT_STOCK=1` forces that.
- `login/` is the login screen: greetd starts `login/start`, which shows `shell/greeter.qml` as the user "greeter" from a copy in `/usr/local/share/mosslight`. `login/install.sh` installs or updates that copy, `login/remove.sh` brings the text login back. `bin/mosslight-look` carries your style, world and level over to it. If it cannot start, a text login appears instead.
- `terminal/` is our foot: the stock terminal plus a scroll bar, drawings that are not shredded when the window becomes narrower, and a size that it remembers. `build.sh` builds `native/foot`; the stock one is used if ours cannot run. `terminal/realm` is the C behind the spells (`native/realm`), `terminal/art` their drawings, `terminal/prompts` the prompts, and `bin/termrc` joins it all to the shell.
- `shell/worlds/<id>/` is everything there is to a world: its paintings by time of day, colours, sound, and its drawing for the terminal.
- `render/` is C. `worlds.c` paints the places, each described in `render/worlds/<id>.c`; `scene.c` makes companions, item icons and carved interface pieces, and fits a painting to your screen in the look of your style; `stat.c` is the system monitor. `render/all.sh harbour` paints one world again.
- Settings: `~/.config/mosslight/settings.json`. Quests, levels, wardrobe, notes, timers, trinkets: `~/.local/share/mosslight/journal.json`. Cache: `~/.cache/mosslight` (safe to delete).

## Keeping it fast
- Scenery is a painting, made ahead of time and fitted to your screen once. What moves in it is little, small and slow, and nothing moves when it is covered or nobody is there. Companions keep their own time (60 pictures a second while they move), because the eye follows them.
- An animated window is photographed once and the picture is moved, so programs do not redraw during effects.
- Nothing written in Python stays running.
- Long lists live in a gallery that only makes the cards in sight (`kit/Gallery.qml`), and each page of Settings is loaded when it is opened.
- `bin/mosslight-shell` starts the interface with an allocator that hands memory back soon after use. Wild magic keeps the pictures of two spells, not of all.

- The window manager paints before other programs run (`go_first()` in `compositor/anim.c`), and keeps time itself on screens that cannot (`anim_may_paint()`), such as those of virtual machines.

**In a virtual machine** the processor draws everything, for programs too: a browser or editor alone can keep two or three cores busy while it starts or shows moving pictures. Give it about half of the computer's cores, not all of them, and 128 MB of video memory. With *3D acceleration* switched on in the settings of the machine you can try *Settings > Display > Draw the desktop with: Graphics card*; if that does not work, the processor takes over by itself.

## If something breaks
Press Ctrl+Alt+F2, log in, and read `~/.local/state/mosslight/session.log` (older sessions beside it; the Chronicle program shows and explains them). Moving `settings.json` away restores the defaults. `mosslight-index --check` explains modules that do not show up.
Locked out by the lock screen? From that console: `rm $XDG_RUNTIME_DIR/mosslight-locked; pkill labwc` (this ends the session).
After a labwc or wlroots update, run `mosslight-update` to get the window effects back.

## Working on Mosslight
- `tests/check.sh` checks scripts, data files and package names in a few seconds. `tests/smoke.sh` starts the desktop (or, with `login`, the login screen) without a monitor and photographs it. `tests/terminal.py` tries every spell of the terminal and lets the dungeon play itself. GitHub runs all three after a complete installation on a fresh Arch, on every change and every Monday.
- A new package goes in a list in `install/packages`; a new step of the installation is a file in `install/steps`. Nothing else has to know.
- After changing `shell/`, `login/install.sh` brings the login screen's copy up to date.
- **To publish a version**, write what is new in [CHANGELOG.md](CHANGELOG.md) under a heading with its number, such as `## 2.0.0`, commit, and run `tools/release.sh 2.0.0`.
- `make-sprites.py`, `make-ambience.py`, `make-assets.py` and `render/all.sh` draw the artwork and make the sounds again; the results are in the repository, so this is only needed after changing them.

## License
Mosslight is free software under the [GPL-2.0](LICENSE). You may use, change and share it; versions you hand on stay under the same license, with their source.

`compositor/` changes [labwc](https://github.com/labwc/labwc) (GPL-2.0), and `terminal/` changes [foot](https://codeberg.org/dnkl/foot) (MIT). The source of foot comes along unchanged in `terminal/`, with its license inside; that of labwc is fetched while installing. The font Cinzel is by Natanael Gama, under the Open Font License in `fonts/`. All places, characters, items, cursors, tunes and sounds are original and made by the code here.
