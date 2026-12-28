.pragma library
// Words and things for Tales.qml: where companions can be sent, what they bring home, and what happened on the way.
var PLACES = [
    // the id is also the kind of world it looks like: one with that among its "tags"
    { id: "meadow", name: "The near meadow", icon: "leaf", minutes: 10, glints: [1, 2], find: .35, about: "Clover, bees, and a gate that squeaks" },
    { id: "road", name: "The old road", icon: "compass", minutes: 45, glints: [2, 4], find: .55, about: "Milestones, most of them honest" },
    { id: "barrow", name: "The barrow downs", icon: "shield", minutes: 120, glints: [4, 7], find: .75, about: "Quiet hills with doors in them" },
    { id: "stair", name: "The deep stair", icon: "crystal", minutes: 300, glints: [7, 12], find: .9, about: "Nobody has counted the steps twice" },
    { id: "star", name: "Where the star fell", icon: "stars", minutes: 600, glints: [12, 20], find: 1, about: "Still warm, they say" } ]
// rare: 0 common, 1 uncommon, 2 rare, 3 one of a kind
var TRINKETS = [
    ["button", "Brass button", "coin", 0, "Off a coat that has seen things"], ["feather", "Grey feather", "quill", 0, "Dropped on purpose, by the look of it"], ["acorn", "Polished acorn", "leaf", 0, "It rattles. Something is home"], ["string", "Ball of string", "note", 0, "Four yards, nine knots"], ["pebble", "Warm pebble", "heart", 0, "It stays warm. Nobody knows why"], ["tooth", "Dragon's milk tooth", "moon", 0, "Somebody small is very proud"],
    ["key", "Key to no door", "key", 1, "Tried on eleven doors so far"], ["map", "Half a map", "map", 1, "The better half, by all accounts"], ["bell", "Silver bell", "bell", 1, "Rings a little before you shake it"], ["vial", "Bottled dusk", "potion", 1, "Do not open before evening"], ["dice", "Honest die", "dice", 1, "Lands on what you deserve"], ["horn", "Tin horn", "horn", 1, "One note, held with conviction"],
    ["lens", "Finder's lens", "lens", 2, "Shows what you lost, never where"], ["rune", "Humming rune", "runes", 2, "In tune with something far below"], ["seal", "Seal of the Seventh Warden", "shield", 2, "The other six want it back"], ["glass", "Hour that was saved", "hourglass", 2, "Use it well"], ["mirror", "Yesterday's mirror", "mirror", 2, "You looked tired"], ["ember", "Ember that won't go out", "flame", 2, "Handy in the rain"],
    ["crown", "Crown of a very small king", "crown", 3, "It fits a thumb"], ["star", "Piece of the star", "glint", 3, "It hums when you are kind"], ["book", "Book that ends with you", "book", 3, "The last page is still blank"], ["orb", "Eye of the storm", "orb", 3, "Perfectly calm inside"] ]
    .map(function (t) { return { id: t[0], name: t[1], icon: t[2], rare: t[3], about: t[4] } })
var RARE = ["Common", "Uncommon", "Rare", "One of a kind"], TINT = ["#c8c2b4", "#7fd68a", "#6fb4ff", "#ffb35c"]
// "%w" is the traveller's name
var ON_THE_WAY = ["%w shared a sandwich with a scarecrow.", "It rained for exactly as long as it took to find shelter.", "%w was asked for directions by a signpost.", "A goose followed %w for a mile and then thought better of it.", "%w took the short cut. It was longer.", "Somebody had left a lantern burning. %w trimmed the wick and moved on.", "%w slept under a hedge and woke up under a different one.", "A tinker sold %w a hole. A good one, too.", "%w won a riddle contest against a well.", "There was a troll. There was a toll. %w paid in compliments."]
var THERE = {
    meadow: ["%w lay in the grass and named every cloud.", "The bees had a meeting. %w was allowed to listen.", "%w found the squeak in the gate and let it stay."],
    road: ["The milestones went four, five, five, seven.", "%w walked a while with a pedlar who sold mostly advice.", "Wagon tracks led into a pond, and out again."],
    barrow: ["One of the doors was ajar. %w knocked first.", "Somebody down there was humming. %w hummed back.", "%w left a coin on the threshold, and took one that had been left."],
    stair: ["On step four hundred and two, someone had written \"nearly\".", "The dark at the bottom said good evening.", "%w counted the steps. The steps counted %w."],
    star: ["The grass grew in rings, all of them silver.", "It was smaller than expected, and very polite.", "For a while there was no sound at all, and then all of it."] }
var HOME = ["%w came home with muddy feet and a grin.", "%w was back before the kettle boiled over.", "%w arrived, sat down, and was asleep at once.", "\"Again?\" said %w, on the doorstep."]
// what may hang on the notice board; "of" is a count in the journal
var BOUNTIES = [
    { id: "pet", t: "Cheer up a companion", n: 3, of: "pets", icon: "heart" }, { id: "quest", t: "Finish two quests", n: 2, of: "questsDone", icon: "quest" }, { id: "one", t: "Finish a quest", n: 1, of: "questsDone", icon: "quest" }, { id: "focus", t: "Sit through a focus session", n: 1, of: "focusDone", icon: "flame" }, { id: "glint", t: "Catch a glint on the desktop", n: 1, of: "glintsFound", icon: "glint" },
    { id: "trip", t: "Bring an expedition home", n: 1, of: "trips", icon: "compass" }, { id: "game", t: "Win a game at the tavern", n: 1, of: "gamesWon", icon: "dice" }, { id: "water", t: "Water the garden", n: 1, of: "waterings", icon: "sprout" }, { id: "ask", t: "Ask the crystal ball", n: 1, of: "questions", icon: "orb" }, { id: "delve", t: "Go down into the dungeon (type delve in a terminal)", n: 1, of: "delves", icon: "swords" }, { id: "fish", t: "Catch three fish (type fishing in a terminal)", n: 3, of: "catches", icon: "wave" }, { id: "chest", t: "Open the chest of the day (type chest in a terminal)", n: 1, of: "chests", icon: "chest" }, { id: "open", t: "Open eight programs", n: 8, of: "opened", icon: "app" } ]
var PLANTS = [{ id: "sun", name: "Sunflower", c: "#ffc83a", d: "#8a5a24" }, { id: "bell", name: "Moonbell", c: "#a9b8ff", d: "#5f6fd0" }, { id: "rose", name: "Hedge rose", c: "#ff8fb0", d: "#c8436f" }, { id: "flame", name: "Emberlily", c: "#ff8a3c", d: "#c0401a" }, { id: "star", name: "Starwort", c: "#f3f0ff", d: "#c9a8ff" }, { id: "frost", name: "Frostcup", c: "#a8ecff", d: "#4fa8d0" }]
