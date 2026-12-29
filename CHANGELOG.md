# What is new

Newest first. The part of a version becomes its page under Releases.

## 1.6.1
**The login screen is checked before the computer relies on it.** Its settings are written in a way that nothing else can get into, looked over afterwards, and if anything is wrong the text login comes back instead of a dead screen. `login/check.sh` does the same check at any time.

## 1.6.0
**The Caravan has arrived**: a trader's wagon in the start menu, with good programs and terminal tools. One click installs, one click opens, two clicks remove. Every ware says why it is there and what to know first, terminal tools show what they look like, and everything comes from Arch's own signed repositories. It has [a repository of its own](https://github.com/DanSaren/mosslight-caravan) and gets newer without Mosslight having to.

**The question for your password belongs to the desktop now**, in the style you use, in place of a plain grey window. While it is open it has the keyboard, so a password cannot end up in another program. Log out and in once for it.

**For those who build on it**: *add-ons*, modules that live in a repository of their own. `mosslight-update` keeps them up to date, `mosslight-addon get ID ADDRESS` adds somebody else's. Small files in `~/.config/mosslight/terminal/rc.d` are read by every new terminal. See MODULES.md.

## 1.5.1
**Sound in VirtualBox and VMware**: apps built on WebKitGTK, such as Tauri apps, fell silent after the first blip. They now play on, about half a second late.

## 1.5.0
**All fifteen worlds are painted anew**, by hand so to speak: brush strokes, ink, leaves and grass instead of plastic-looking scenery, and in every place something is going on. A dragon sleeps on its hoard, a train waits at the last station, a raven keeps the gate of the moor, cats as tall as houses guard the oasis. Sharper as well, made for screens of 1920x1080 and up.

**Every style shows every world.** Retro pixels and Soft paint used to know only a few places properly. They are now a look that any world gets, also your own.

**Calmer.** Fewer things drift by, slower and smaller; the birds, the cartoon fish and the flickering flames are gone, and lanterns breathe instead. The scenery takes about a third of the processor time it did. *Depth*, where the picture follows the mouse, is off unless you switch it on.

**Files**
- Right-click an empty spot for a menu of the folder: view, sort, refresh, paste, undo, new, terminal, Places, properties. In the list, the empty part of a row counts as an empty spot, and there is always some room below the last file.
- How files are sorted is remembered.

**The mouse wheel scrolls every window with a scroll bar**, smoothly. In Settings it no longer changes a slider that happens to be under the mouse.

**Terminal**
- Drawings survive a resize: they are cut off when the window becomes narrower, and whole again when there is room.
- A new terminal opens as large as the last one was.

**For those who build on it**: a world is one folder with all that belongs to it, and says with `tags` what kind of place it is. Nothing else knows worlds by name. A `worlds/<id>.json` of your own keeps working. See MODULES.md.

## 1.4.0
**The terminal got its share of the magic**, drawn in letters and colour. Open a new one, and type `spells`.

**A greeting that is alive.** The world you are in, drawn in letters: its lamps light up what stands around them, stars and moon come out at night, and it is composed anew every time. All fifteen worlds. The painting is still there, and so are your character and your companion (Settings > Terminal).

**For the working day**
- `cast COMMAND` runs something long behind a casting bar. It remembers how long that took, so the bar knows how far it is. What was said is shown when it fails.
- `warp NAME` takes you back to a folder you were in; `warp` alone opens a portal with a list.
- `loot` shows what takes the room, in the colours of its rarity. `inspect` shows a file as a card, `map` a folder as a dungeon with rooms and hoards.
- `quest` is a proper quest log: `quest done 2` finishes one.
- `hero` shows your character, and what the computer is made of.
- A misspelled command gets a suggestion, and a command that took long calls you when you are looking at something else.

**For the evening**
- `delve`: a dungeon of three floors, different every time. Keys and locked doors, cracked walls, a sword that throws its light while your hearts are full, spells to learn, loot from poor to legendary, and three lords who say what they are about to do. Your calling decides what you start with.
- `fishing`: a rod, and a lake that mirrors the world above it. Eighteen things to catch, some only in certain worlds; `fishing book` keeps count.
- `camp`: a fire to sit by with your companion. `camp 25` for twenty-five minutes.
- `chest`: one every day. `say`: your companion says it.

**Six prompts.** One counts in hearts: a command that fails costs half a heart, and one that works heals it.

**Entering a new folder is a discovery**, with a little experience. What you win in the terminal counts on the desktop: glints, trinkets, four new deeds and three new bounties.

**Better**: the greeting knows the names of all worlds, also of your own.

## 1.3.1
**Several windows at once no longer bring the desktop to its knees**, above all in virtual machines. Log out and in once for it.
- The screen of a virtual machine has no rhythm of its own, and everything that moved was painted as often as the processor could manage. The window manager now beats time itself: 60 pictures a second, and fewer when painting takes long.
- When the screen was still busy, the picture was painted again and again, and then the whole screen was reset, which felt like a hiccup. Now it waits.
- Painting goes before other programs. With thirty busy programs beside it, the window manager used to wait for the processor a quarter of the time; now about one percent. Programs start one step behind the desktop.
- "Automatic" effort no longer turns everything up because there are many cores, when there is no graphics card to use them.
- Should drawing with the graphics card fail at login, the processor takes over.

**Fire to sit by.** Candles have small, quiet flames, braziers a low bed of fire, and the campfire of a focus session has calmed down too.

## 1.3.0
**Properties**, for every program, file and folder: right-click it, or press Alt+Enter.
- Programs: version, where it came from, size, when it was installed, whether it is running and how much memory it takes, what it starts, which files it opens, what it needs.
- Files and folders: size and size on disk, what is inside, dates, what opens it, who may read or change it (your own can be switched there), and a checksum for downloads.
- Every line can be copied.

**Fuller menus.** Programs have *Open file location*, *Copy as path* and *Uninstall...* (which shows what goes, and asks first), on the desktop, in the start menu and on the taskbar. Shortcuts to programs on the desktop are treated as programs. *Copy as path* is there for files too.

**Signs that say what they mean.** Thirteen new icons: *Remove from the desktop* no longer shows a map, pinning shows a pin, *Rename* a name tag, *Save* a disk, and the pages Taskbar, Desktop and Performance got pictures of their own.

## 1.2.0
**Window buttons.** Firefox, VS Code and other programs that draw their own title bar show minimise and maximise again, not only the cross. They also follow the light or dark of your style (Settings > Windows, if you would rather not). Restart a program to see it.

**Settings, designed anew**
- World, Style and Magic open with a large picture of what you have now, and their settings right below it.
- Everything there is to choose from waits in a gallery of its own, with search, filters and as many columns as fit. Only what is in sight is drawn, so a hundred worlds are no slower than ten, and never in the way.
- Settings lie in named groups, with their controls lined up. In a small window the chapters fold to their icons, and the window can be made much smaller.
- Widgets, companions, modules and startup programs show what is in use; the rest is one click away.

**Tidier everywhere**: the Sanctum tells switches from places to go and is no taller than it needs to be. The start menu, Hearth, burrow, Hourglass, Expeditions, tavern, Chronicle, Scribe, Task Manager and workshop have more air and one kind of header and tabs.

**Calmer magic.** Tide, Grove, Void and Radiance no longer cover the whole window: one wave, a flowering vine that parts, a small whirling hole, and a single ray of light. Log out and in once to see them.

**Lighter**
- The interface needs about a quarter less memory, and wild magic keeps two spells at hand instead of all of them.
- A helper that watched the network stayed behind each time the interface restarted. No more.

**Better**: programs on the desktop show their own name and picture instead of "something.desktop".

## 1.1.0
**The style workshop** (Super+Shift+D). Design your own style with sliders, switches and a colour picker, give it a name, and watch the whole desktop follow. Undo, copies, "Surprise me", a check that text stays readable, and one file to share it with.

**New to choose from**
- Six styles: Verdant court, Sunken court, Crimson court, Dawn chapel (a bright one), Brass works, Aether glass.
- Five worlds: Sunspear Oasis, Gullwick Harbour, the Candle Archive, Glowcap Hollow, Cogspire. Each with its own sound.
- Five schools of magic: tide, grove, void, radiance, clockwork. Log out and in once to see them.
- Six more companions: a cat, an owl, a dragon hatchling, a slime, a mushroom and a will-o'-the-wisp. Up to four live on the desktop together, and all of them fit the wardrobe, which has grown too.

**Companions move smoothly now**, at 60 pictures a second, however slowly the scenery goes. Settings > Companion has a thrifty setting.

**Widgets**: every one can be made larger or smaller by its lower corners. Parchment notes have a scroll bar, colours, and as many sheets as you like. New: hero frame, notice board, astrolabe, almanac, the bard, garden pot, crystal ball, portrait, sandglass.

**New modules**
- Expeditions: send a companion out, and see what comes home. Trinkets to collect, tales to read.
- Character sheet, and a tavern with three games.
- Hourglass (timers, alarms, stopwatch), Scrying pool (all windows at once, Super+Tab), Abacus (calculator and measures), Glyphs (emoji and signs), Spellbook (every shortcut, Super+/), Dye dropper.
- Candlelight for the evening, a candle that keeps the computer awake, battery and brightness on laptops, and keys for brightness and play.

**Better**
- Menus inside windows close when you click anywhere else, also on the desktop, the taskbar or another window of ours.
- Clearer icons: folders look like folders, archives have a zipper, the world is a globe, and Cut, Copy, Paste, Trash, Undo and the window commands got pictures of their own.
- Your own styles are shown on the login screen as well.
- Adding a style or world no longer restarts the desktop.

## 1.0.1
- Installing no longer depends on Codeberg: the source of the terminal comes along.
- When a server does not answer, the installer says so and gives up sooner, instead of seeming frozen.
- The one-line install shows how far the download is.

## 1.0.0
The first public version.
- The desktop: six styles, ten worlds, schools of magic for windows, quests and a companion called Pip.
- The login screen, dressed like the desktop of whoever was there last.
- One installer in small steps, `mosslight-update` for newer versions, `uninstall.sh` to leave.
