pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Things that build up over time: quests, glints spent, Pip's wardrobe. Kept apart from settings so a reset never touches them.
Singleton {
    id: j
    property alias d: ad
    readonly property var shop: [
        { id: "scarf-red", slot: "scarf", v: "red", name: "Red scarf", cost: 0 }, { id: "scarf-blue", slot: "scarf", v: "blue", name: "River scarf", cost: 3 }, { id: "scarf-gold", slot: "scarf", v: "gold", name: "Harvest scarf", cost: 6 },
        { id: "hat-crown", slot: "hat", v: "crown", name: "Flower crown", cost: 5 }, { id: "hat-wool", slot: "hat", v: "wool", name: "Woolly hat", cost: 8 }, { id: "hat-cap", slot: "hat", v: "cap", name: "Toadstool cap", cost: 10 }, { id: "lantern-moon", slot: "lantern", v: "moon", name: "Moon lantern", cost: 15 },
        { id: "scarf-moss", slot: "scarf", v: "moss", name: "Moss scarf", cost: 4 }, { id: "scarf-violet", slot: "scarf", v: "violet", name: "Dusk scarf", cost: 6 }, { id: "hat-wizard", slot: "hat", v: "wizard", name: "Wizard's hat", cost: 14 }, { id: "hat-king", slot: "hat", v: "king", name: "Small crown", cost: 25 }, { id: "lantern-rose", slot: "lantern", v: "rose", name: "Rose lantern", cost: 18 } ]
    function owns(id) { return id === "scarf-red" || ad.owned.includes(id) }
    function earn(n) { Config.s.glints += n; ad.glintsFound += n; gain(5 * n) }
    // experience: level n needs 30 * (n - 1)^2
    function levelFor(xp) { return 1 + Math.floor(Math.sqrt(xp / 30)) }
    readonly property int level: levelFor(ad.xp)
    readonly property real progress: (ad.xp - 30 * Math.pow(level - 1, 2)) / (30 * (2 * level - 1))
    readonly property string rank: rankFor(level)
    function rankFor(level) { return ["Wanderer", "Lamplighter", "Pathfinder", "Hedge Scholar", "Gatekeeper", "Stone-reader", "Warden", "Storm-walker", "Lorekeeper", "Keeper of the Light"][Math.min(9, Math.floor((level - 1) / 2))] }
    function gain(n) { var was = level; ad.xp += n; if (Config.s.levels && level > was) { App.blip("done"); App.zone("Level " + level, rank) } check.restart() }
    readonly property var deedList: [
        { id: "first", name: "First Light", how: "Find a glint", ok: () => ad.glintsFound >= 1 }, { id: "ten", name: "Magpie", how: "Find 25 glints", ok: () => ad.glintsFound >= 25 },
        { id: "quest", name: "Word Kept", how: "Finish a quest", ok: () => ad.questsDone >= 1 }, { id: "quests", name: "Dependable", how: "Finish 20 quests", ok: () => ad.questsDone >= 20 },
        { id: "fire", name: "Fire-watcher", how: "Sit through a focus session", ok: () => ad.focusDone >= 1 }, { id: "fires", name: "Long Night", how: "Sit through 10 focus sessions", ok: () => ad.focusDone >= 10 },
        { id: "pet", name: "Good Company", how: "Pet your companion 10 times", ok: () => ad.pets >= 10 }, { id: "dress", name: "Well Dressed", how: "Own three pieces for the wardrobe", ok: () => ad.owned.length >= 3 },
        { id: "travel", name: "Far Traveller", how: "Visit five worlds", ok: () => ad.seen.length >= 5 }, { id: "world", name: "Every Road", how: "Visit every world there is", ok: () => Registry.worlds.filter(w => !w.mine).every(w => ad.seen.includes(w.id)) },
        { id: "styles", name: "Many Lenses", how: "See the world in three styles", ok: () => ad.styles.length >= 3 }, { id: "level", name: "Seasoned", how: "Reach level 5", ok: () => level >= 5 },
        { id: "trip", name: "There and Back", how: "Send a companion on an expedition", ok: () => ad.trips >= 1 }, { id: "trips", name: "Seasoned Guide", how: "Finish 15 expeditions", ok: () => ad.trips >= 15 },
        { id: "curio", name: "Curio Shelf", how: "Collect six different trinkets", ok: () => Object.keys(ad.trinkets).length >= 6 }, { id: "curios", name: "Museum Piece", how: "Collect every trinket", ok: () => Object.keys(ad.trinkets).length >= Tales.trinkets.length },
        { id: "game", name: "Regular at the Tavern", how: "Win five games", ok: () => ad.gamesWon >= 5 }, { id: "bloom", name: "Green Thumb", how: "Bring three plants into flower", ok: () => (ad.garden.blooms || 0) >= 3 },
        { id: "bounty", name: "Name on the Board", how: "Finish a whole day's bounties", ok: () => (ad.bounty.full || 0) >= 1 }, { id: "calling", name: "A Calling", how: "Choose what kind of hero you are", ok: () => ad.calling !== "" },
        { id: "delve", name: "Into the Dark", how: "Type \"delve\" in a terminal, and go down", ok: () => ad.delves >= 1 }, { id: "daylight", name: "Daylight", how: "Beat all three lords of the dungeon", ok: () => ad.delvesWon >= 1 },
        { id: "angler", name: "Patient Angler", how: "Catch ten kinds of fish: \"fishing\", in a terminal", ok: () => Object.keys(ad.fish).length >= 10 }, { id: "atlas", name: "Keys to the Kingdom", how: "Open seven daily chests: \"chest\", in a terminal", ok: () => ((ad.bounty.more || {}).chests || 0) >= 7 },
        { id: "smith", name: "Style of Your Own", how: "Design a style in the workshop", ok: () => Registry.styles.some(s => s.mine) }, { id: "high", name: "Lamplight Legend", how: "Reach level 15", ok: () => level >= 15 } ]
    Timer { id: check; interval: 1500; running: true; onTriggered: { if (Theme.world && !ad.seen.includes(Theme.world)) ad.seen = ad.seen.concat([Theme.world]); if (!ad.styles.includes(Theme.skin.id)) ad.styles = ad.styles.concat([Theme.skin.id])
        var got = j.deedList.filter(q => !ad.deeds.includes(q.id) && q.ok()); if (!got.length) return; ad.deeds = ad.deeds.concat(got.map(q => q.id)); if (Config.s.levels) got.slice(0, 2).forEach(q => App.notify("Deed done: " + q.name, q.how)); j.gain(15 * got.length) } }
    Connections { target: ad; function onPetsChanged() { check.restart() } function onOwnedChanged() { check.restart() } function onTripsChanged() { check.restart() } function onTrinketsChanged() { check.restart() } function onGamesWonChanged() { check.restart() } function onGardenChanged() { check.restart() } function onBountyChanged() { check.restart() } function onCallingChanged() { check.restart() } function onDelvesChanged() { check.restart() } function onFishChanged() { check.restart() } }
    Connections { target: Theme; function onWorldChanged() { check.restart() } }
    Connections { target: Config.s; function onStyleChanged() { check.restart() } }
    function buy(it) { if (!owns(it.id)) { if (Config.s.glints < it.cost) return false; Config.s.glints -= it.cost; ad.owned = ad.owned.concat([it.id]); App.blip("glint") } ad[it.slot] = ad[it.slot] === it.v ? "none" : it.v; return true }
    function addQuest(t) { t = t.trim(); if (t) ad.quests = ad.quests.concat([{ t: t, done: false, paid: false }]) }
    function toggleQuest(i) { var a = JSON.parse(JSON.stringify(ad.quests)), q = a[i]; q.done = !q.done; if (q.done && !q.paid) { q.paid = true; ad.questsDone++; earn(1); gain(15); App.blip("glint"); App.pip("quest") } ad.quests = a }
    // from the terminal (terminal/realm): what somebody did there. Kept within bounds, whatever was asked for
    function within(n, most) { return Math.max(0, Math.min(most, Math.round(n) || 0)) }
    function reward(xp, glints, why) { xp = within(xp, 40); glints = within(glints, 3); if (glints) earn(glints); if (xp) gain(xp); if (glints) App.blip("glint"); if (why) App.notify(why, "+" + xp + " xp" + (glints ? ", " + glints + (glints === 1 ? " glint" : " glints") : "")) }
    function delved(floor, won, xp, glints) { ad.deepest = Math.max(ad.deepest, within(floor, 3)); if (won) ad.delvesWon++; ad.delves++; if (glints > 0) earn(within(glints, 6)); gain(within(xp, 200)); App.blip(won ? "done" : "close") }
    function caught(id, cm, rare) { if (!/^[a-z]{1,23}$/.test(id)) return; var f = Object.assign({}, ad.fish), o = f[id] || { n: 0, best: 0 }; f[id] = { n: o.n + 1, best: Math.max(o.best, within(cm, 999)) }; ad.fish = f; if (rare > 0) { ad.catches++; gain(1 + 2 * within(rare, 5) + (o.n ? 0 : 3)); App.blip("pip") } if (rare >= 4) earn(2) }
    function dropQuest(i) { ad.quests = ad.quests.filter((x, k) => k !== i) }
    function used(n) { var u = Object.assign({}, ad.uses); u[n] = (u[n] || 0) + 1; ad.uses = u }

    property int focusLeft: 0
    property bool focusing: false
    function startFocus() { if (!focusLeft) focusLeft = Config.s.focusMinutes * 60; focusing = true; App.pip("focus") }
    function stopFocus() { focusing = false; focusLeft = 0 }
    Timer { interval: 1000; repeat: true; running: j.focusing; onTriggered: if (--j.focusLeft <= 0) { j.stopFocus(); ad.focusDone++; j.earn(2); j.gain(25); App.blip("done"); App.notify("The fire's burned down", "Focus session finished. You earned 2 glints. Go and stretch.") } }
    Timer { interval: 3600000; repeat: true; running: Config.s.restReminder && !j.focusing; onTriggered: App.pip("rest") }

    FileView { id: fv; path: Quickshell.env("HOME") + "/.local/share/mosslight/journal.json"; watchChanges: true; blockLoading: true; printErrors: false; onFileChanged: reload(); onAdapterUpdated: save.restart(); onLoadFailed: save.restart()
        JsonAdapter { id: ad; property var quests: []; property var owned: []; property string scarf: "red"; property string hat: "none"; property string lantern: "none"; property int pets: 0; property int questsDone: 0; property int focusDone: 0; property int xp: 0; property int glintsFound: 0; property var deeds: []; property var seen: []; property var styles: []; property var uses: ({}); property var notes: ({}); property var timers: []; property var alarms: []; property var trip: ({}); property var trinkets: ({}); property int trips: 0; property var tales: []; property var garden: ({}); property var bounty: ({}); property string calling: ""; property int gamesWon: 0; property string chest: ""; property var fish: ({}); property int catches: 0; property int delves: 0; property int delvesWon: 0; property int deepest: 0; property var best: ({}) } }
    Timer { id: save; interval: 400; onTriggered: fv.writeAdapter() }
}
