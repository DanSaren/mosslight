.pragma library
// Colour sums for the style workshop. Colours are "#rrggbb"; Q is the Qt object, which knows about hues.
var KEYS = [["bg", "Background", "Behind everything in a window"], ["panel", "Panels", "Menus, side bars, cards"], ["raised", "Buttons", "Things that stand out"], ["edge", "Edges", "Lines, frames, scroll bars"], ["text", "Text", "What you read"], ["dim", "Quiet text", "Hints and small print"], ["accent", "Main accent", "Titles, what is chosen"], ["accent2", "Second accent", "Switches, good news"], ["danger", "Danger", "Delete, close, errors"]]
var ART = [["metal", "Trim"], ["iron", "Fittings"], ["stone", "Stone"], ["button", "Buttons"], ["on", "Pressed in"], ["gem", "Jewels"], ["gemOn", "Lit jewels"], ["wood", "Taskbar wood"]]
function hex(c) { function q(v) { return Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0") } return "#" + q(c.r) + q(c.g) + q(c.b) }
function mix(Q, a, b, t) { a = Q.color(a); b = Q.color(b); return hex({ r: a.r + (b.r - a.r) * t, g: a.g + (b.g - a.g) * t, b: a.b + (b.b - a.b) * t }) }
function hsl(Q, h, s, l) { return hex(Q.hsla(((h % 1) + 1) % 1, Math.max(0, Math.min(1, s)), Math.max(0, Math.min(1, l)), 1)) }
function hue(Q, c) { var h = Q.color(c).hslHue; return h < 0 ? 0 : h }
function luma(Q, c) { c = Q.color(c); return .3 * c.r + .59 * c.g + .11 * c.b }
// a whole palette from one hue for the walls and one for what shines
function make(Q, h, a, vivid, light) {
    var v = .12 + vivid * .45, k = light ? { bg: [.7, .86], panel: [.75, .79], raised: [.6, .92], edge: [.9, .42], text: [.8, .13], dim: [.5, .34], accent: [1, .30], accent2: [1, .28], danger: [1, .40] } : { bg: [1, .075], panel: [1, .115], raised: [.95, .19], edge: [.75, .50], text: [.8, .93], dim: [.45, .70], accent: [1.7, .70], accent2: [1.5, .66], danger: [1.6, .64] }
    return { bg: hsl(Q, h, v * k.bg[0], k.bg[1]), panel: hsl(Q, h, v * k.panel[0], k.panel[1]), raised: hsl(Q, h, v * k.raised[0], k.raised[1]), edge: hsl(Q, h + (a - h) * .2, v * k.edge[0], k.edge[1]), text: hsl(Q, a, v * k.text[0], k.text[1]), dim: hsl(Q, h, v * k.dim[0], k.dim[1]), accent: hsl(Q, a, .35 + v * k.accent[0] * .9, k.accent[1]), accent2: hsl(Q, a + .42, .30 + v * k.accent2[0] * .7, k.accent2[1]), danger: hsl(Q, .99, .85, k.danger[1]) }
}
// the same palette, turned, washed out or lit differently
function shift(Q, p, turn, vivid, light) { var o = {}; for (var k in p) { var c = Q.color(p[k]), l = c.hslLightness; o[k] = hsl(Q, (c.hslHue < 0 ? 0 : c.hslHue) + (k === "danger" ? 0 : turn), c.hslSaturation * vivid, l + (light > 0 ? (1 - l) : l) * light * .6) } return o }
// what the carved pieces, orbs and title bars should be with these nine colours
function dress(Q, s) {
    var p = s.palette, light = luma(Q, p.bg) > .5, n = function (c) { return c.slice(1) }
    s.art = { metal: n(mix(Q, p.edge, light ? "#ffc040" : "#fff0d0", light ? .35 : .30)), iron: n(mix(Q, p.edge, p.bg, .55)), stone: n(light ? mix(Q, p.panel, "#000000", .36) : p.panel), button: n(light ? mix(Q, p.raised, "#000000", .34) : mix(Q, p.raised, p.panel, .2)), on: n(mix(Q, light ? "#c08a30" : p.raised, p.accent, .32)), gem: n(hsl(Q, hue(Q, p.accent), .85, .45)), gemOn: n(hsl(Q, hue(Q, p.accent2), .70, .50)), wood: n(light ? mix(Q, p.edge, p.panel, .25) : mix(Q, p.panel, p.edge, .16)) }
    s.orbs = [[hsl(Q, hue(Q, p.accent), .85, .58), hsl(Q, hue(Q, p.accent), .75, .16)], [hsl(Q, hue(Q, p.accent2), .80, .56), hsl(Q, hue(Q, p.accent2), .75, .15)]]
    s.ring = [mix(Q, p.edge, "#ffffff", .55), mix(Q, p.edge, "#000000", .55)]
    s.window = Object.assign({}, s.window, { titleTop: light ? mix(Q, p.raised, "#ffffff", .3) : p.raised, titleBottom: light ? mix(Q, p.panel, p.edge, .12) : mix(Q, p.panel, p.bg, .4) }); s.light = light
    return s
}
// is this easy to read? the contrast between two colours, 1 to 21
function contrast(Q, a, b) { function lum(c) { c = Q.color(c); function f(v) { return v <= .03928 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4) } return .2126 * f(c.r) + .7152 * f(c.g) + .0722 * f(c.b) } var x = lum(a), y = lum(b); return (Math.max(x, y) + .05) / (Math.min(x, y) + .05) }
