.pragma library
// Original scenes, drawn procedurally at low resolution then scaled up.
function rng(s) { return function () { s = (s * 1103515245 + 12345) % 2147483648; return s / 2147483648 } }
function R(g, c, x, y, w, h) { g.fillStyle = c; g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)) }
function sky(g, W, H, cols) {
    var n = cols.length, bh = Math.ceil(H / n)
    for (var i = 0; i < n; i++) {
        R(g, cols[i], 0, i * bh, W, bh)
        if (i) for (var x = 0; x < W; x += 2) { R(g, cols[i - 1], x, i * bh, 1, 1); R(g, cols[i - 1], x + 1, i * bh + 1, 1, 1); if (x % 4 === 0) R(g, cols[i - 1], x, i * bh + 3, 1, 1) }
    }
}
function disc(g, c, cx, cy, r) { for (var y = -r; y <= r; y++) { var w = Math.floor(Math.sqrt(r * r - y * y + r * 0.6)); R(g, c, cx - w, cy + y, w * 2 + 1, 1) } }
function hills(g, W, H, c, base, amp, f, ph) { for (var x = 0; x < W; x++) { var y = base + Math.sin(x * f + ph) * amp + Math.sin(x * f * 2.7 + ph * 2) * amp * 0.4; R(g, c, x, y, 1, H - y) } }
function known(w) { return ["forest", "ruins", "cavern", "isles", "village"].indexOf(w) >= 0 }
function posterize(g, W, H) { var im = g.getImageData(0, 0, W, H), d = im.data, B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]; for (var y = 0, i = 0; y < H; y++) for (var x = 0; x < W; x++, i += 4) { var t = (B[(y & 3) * 4 + (x & 3)] / 16 - .47) * 26; for (var k = 0; k < 3; k++) d[i + k] = Math.max(0, Math.min(255, Math.round((d[i + k] + t) / 28) * 28)); d[i + 3] = 255 } g.putImageData(im, 0, 0) }
function ground(H) { return Math.round(H * 0.80) }

function back(g, W, H, w) {
    var r = rng(77), i, x, y; g.clearRect(0, 0, W, H)
    if (w === "forest") {
        sky(g, W, H, ["#12263a", "#17334a", "#1f4757", "#2d6160", "#4a7f68", "#7da070"])
        for (i = 0; i < 40; i++) R(g, i % 5 ? "#6f9aa0" : "#f4f0c8", r() * W, r() * H * 0.4, 1, 1)
        disc(g, "#2b5561", W * 0.72, 38, 21); disc(g, "#f2eec4", W * 0.72, 38, 14); disc(g, "#dcd8a4", W * 0.72 + 4, 35, 3); disc(g, "#dcd8a4", W * 0.72 - 5, 42, 2)
        hills(g, W, H, "#2b5a56", H * 0.56, 9, 0.021, 1); hills(g, W, H, "#214a46", H * 0.65, 7, 0.034, 3)
    } else if (w === "ruins") {
        sky(g, W, H, ["#2f8ea3", "#23758f", "#1a5d7a", "#144864", "#0f3650", "#0b283f"])
        for (i = 0; i < 6; i++) { x = i * W / 6 + r() * 20; for (y = 0; y < H * 0.8; y++) R(g, "rgba(190,245,235,0.08)", x + y * 0.35, y, 9 + y * 0.06, 1) }
        hills(g, W, H, "#113f5a", H * 0.62, 8, 0.028, 2)
        for (i = 0; i < 6; i++) { x = i * W / 6 + 12; y = H * 0.42 + r() * 30; R(g, "#185370", x, y, 9, H); R(g, "#1d6380", x - 2, y, 13, 3) }
    } else if (w === "cavern") {
        sky(g, W, H, ["#150b14", "#1e0f1a", "#2a141f", "#3c1b22", "#582622", "#7a3420"])
        for (i = 0; i < W; i += 7) { var l = 12 + r() * 46; for (y = 0; y < l; y++) R(g, i % 3 ? "#2a1620" : "#221019", i + y * 3.5 / l, y, 7 * (1 - y / l) + 1, 1) }
        hills(g, W, H, "#341a22", H * 0.6, 10, 0.05, 1)
    } else if (w === "isles") {
        sky(g, W, H, ["#4a9bd4", "#62aede", "#7dc1e6", "#9ad2ec", "#bbe3ef", "#dcf1ee"])
        disc(g, "#cdeaf0", W * 0.2, 34, 17); disc(g, "#fff3b8", W * 0.2, 34, 11)
        hills(g, W, H, "#a8d8e6", H * 0.78, 6, 0.03, 0)
    } else {
        sky(g, W, H, ["#0e1030", "#151840", "#1d2350", "#283262", "#384678", "#52628f"])
        for (i = 0; i < 70; i++) R(g, i % 4 ? "#8890c8" : "#ffffff", r() * W, r() * H * 0.5, 1, 1)
        for (x = 0; x < W; x++) { y = 34 + Math.sin(x * 0.03) * 12 + Math.sin(x * 0.011) * 9; for (i = 0; i < 26; i += 2) R(g, "rgba(120,240,200," + (0.20 * (1 - i / 26)) + ")", x, y + i, 1, 2) }
        for (i = 0; i < 4; i++) { var px = i * W / 3 - 10, ph = 50 + r() * 26; for (y = 0; y < ph; y++) { R(g, "#333f70", px - y, H * 0.42 + y + 20, y * 2, 1); if (y < 13 + (y % 3)) R(g, "#c3cdf0", px - y, H * 0.42 + y + 20, y * 2, 1) } }
        hills(g, W, H, "#414f85", H * 0.70, 5, 0.03, 2)
    }
}
// horizontally tiling strip of drifting things
function drift(g, W, H, w) {
    var r = rng(5), i, k; g.clearRect(0, 0, W * 2, H)
    var c = { forest: "rgba(210,235,215,0.10)", ruins: "rgba(160,230,230,0.07)", cavern: "rgba(255,140,70,0.07)", isles: "rgba(255,255,255,0.85)", village: "rgba(200,210,255,0.12)" }[w]
    for (i = 0; i < 7; i++) { var x = r() * (W - 60), y = (w === "isles" ? 0.08 + r() * 0.42 : 0.42 + r() * 0.3) * H, n = 28 + r() * 30
        for (k = 0; k < 2; k++) { R(g, c, x + k * W, y, n, 4); R(g, c, x + 5 + k * W, y - 3, n * 0.55, 3); R(g, c, x + 10 + k * W, y - 5, n * 0.25, 2) } }
}
function tree(g, x, gy, h, r) {
    R(g, "#1a2620", x, gy - h, 7, h); R(g, "#3a3a2c", x + 1, gy - h, 2, h); R(g, "#1a2620", x - 3, gy - 3, 13, 3)
    for (var i = 0; i < 9; i++) { var w = 16 + r() * 18; R(g, ["#1b3f35", "#24553f", "#2f6b48"][i % 3], x + 3 - w / 2 + (r() - 0.5) * 16, gy - h - 12 + i * 4, w, 6) }
    for (i = 0; i < 6; i++) R(g, "#5c9a5a", x - 12 + r() * 28, gy - h - 10 + r() * 24, 2, 1)
}
function land(g, W, H, w) {
    var r = rng(21), gy = ground(H), i, x, y; g.clearRect(0, 0, W, H)
    if (w === "forest") {
        for (i = 0; i < 8; i++) { x = i * W / 7 - 10 + r() * 14; if (i === 3 || i === 5) continue; tree(g, x, gy + 2, 46 + r() * 34, r) }
        R(g, "#1c3c2c", 0, gy, W, H); R(g, "#3f7f4a", 0, gy, W, 2); R(g, "#2b5c39", 0, gy + 2, W, 3)
        for (i = 0; i < W; i += 3) R(g, i % 2 ? "#5da05a" : "#3f7f4a", i, gy - 1 - r() * 2, 1, 2)
        R(g, "#6d5538", W * 0.40, gy - 46, 2, 46); R(g, "#6d5538", W * 0.40, gy - 46, 14, 2) // lantern post
        for (i = 0; i < 9; i++) { x = r() * W; R(g, "#d8cfa8", x, gy - 3, 2, 3); R(g, "#c9604c", x - 1, gy - 5, 4, 2); R(g, "#f3e6c0", x, gy - 5, 1, 1) }
        R(g, "#25566a", W * 0.52, gy + 7, 74, 9); R(g, "#3c7f8c", W * 0.52 + 6, gy + 9, 28, 1); R(g, "#f2eec4", W * 0.52 + 44, gy + 11, 12, 1)
    } else if (w === "ruins") {
        R(g, "#c2b083", 0, gy, W, H); R(g, "#dccb9c", 0, gy, W, 2); R(g, "#a3936c", 0, gy + 9, W, H)
        for (i = 0; i < 5; i++) { x = i * W / 5 + 14; var h = 28 + r() * 58; R(g, "#6fa39c", x, gy - h, 14, h); R(g, "#8fc4b8", x + 2, gy - h, 3, h); R(g, "#4d7f80", x + 11, gy - h, 3, h); R(g, "#9ad0c2", x - 3, gy - h - 4, 20, 4); R(g, "#6fa39c", x - 3, gy - 4, 20, 4)
            for (y = 0; y < 4; y++) R(g, "#3f8a62", x + r() * 12, gy - h + r() * h * 0.7, 2, 6) }
        for (i = 0; i < 16; i++) { x = r() * W; for (y = 0; y < 5 + r() * 12; y++) R(g, i % 3 ? "#2f8f6a" : "#e0708a", x + (y % 4 < 2 ? 0 : 1), gy - y * 2, 2, 2) }
    } else if (w === "cavern") {
        for (i = 0; i < 8; i++) { x = i * W / 7 - 6 + r() * 16; h = 14 + r() * 26; var cc = i % 2 ? ["#7b4fc4", "#b58bff"] : ["#c25a2c", "#ffb066"]; for (y = 0; y < h; y++) { var ww = Math.min(y, 7); R(g, cc[0], x - ww / 2, gy - h + y, ww + 1, 1); R(g, cc[1], x - ww / 2, gy - h + y, 2, 1) } }
        R(g, "#2b1820", 0, gy, W, H); R(g, "#57303a", 0, gy, W, 2)
        for (i = 0; i < 30; i++) R(g, "#3d222b", r() * W, gy + 3 + r() * 30, 5, 2)
        R(g, "#d9481c", 0, gy + 12, W, 9); R(g, "#ff8a2a", 0, gy + 13, W, 5)
    } else if (w === "isles") {
        var isl = [[0.36, 0.52, 44], [0.62, 0.36, 34], [0.86, 0.55, 40]]
        isl.forEach(function (q) { var cx = W * q[0], cy = H * q[1], n = q[2]
            for (y = 0; y < n * 0.6; y++) R(g, y % 5 ? "#8a6a52" : "#725440", cx - (n / 2) * (1 - y / (n * 0.62)), cy + y, n * (1 - y / (n * 0.62)), 1)
            R(g, "#4f9e4c", cx - n / 2 - 1, cy - 3, n + 2, 4); R(g, "#86cf62", cx - n / 2 - 1, cy - 4, n + 2, 2)
            R(g, "#6d4a34", cx - 9, cy - 14, 2, 10); disc(g, "#3f8a45", cx - 8, cy - 17, 6); disc(g, "#6cbf5a", cx - 10, cy - 19, 3) })
        R(g, "#4f9e4c", 0, gy, W, H); R(g, "#9adb6a", 0, gy, W, 3); R(g, "#3f8344", 0, gy + 12, W, H)
        for (i = 0; i < 40; i++) R(g, ["#fff6d0", "#ff9db0", "#ffe07a"][i % 3], r() * W, gy + 2 + r() * 14, 1, 1)
        R(g, "#e9dfc4", W * 0.10, gy - 34, 14, 34); R(g, "#c7bb9c", W * 0.10 + 10, gy - 34, 4, 34); R(g, "#c85a4a", W * 0.10 - 2, gy - 39, 18, 5); R(g, "#5a4a3c", W * 0.10 + 5, gy - 9, 5, 9)
    } else {
        for (i = 0; i < 4; i++) { x = W * (0.07 + i * 0.235); R(g, "#5a4152", x, gy - 21, 36, 21); R(g, "#765768", x, gy - 21, 36, 2); for (y = 0; y < 15; y++) R(g, y < 5 ? "#ffffff" : "#d5dcf5", x + 18 - y * 1.6 - 1, gy - 36 + y, y * 3.2 + 2, 1)
            R(g, "#ffd27a", x + 5, gy - 14, 6, 6); R(g, "#ffd27a", x + 25, gy - 14, 6, 6); R(g, "#5a4152", x + 8, gy - 14, 1, 6); R(g, "#5a4152", x + 28, gy - 14, 1, 6); R(g, "#33222f", x + 15, gy - 11, 6, 11); R(g, "#6a5060", x + 27, gy - 39, 5, 10) }
        for (i = 0; i < 6; i++) { x = i * W / 5 - 3 + r() * 8; for (y = 0; y < 26; y++) { ww = (y % 9) * 1.2 + y * 0.3 + 1; R(g, y % 9 < 3 ? "#e6ecff" : "#2c5560", x - ww / 2, gy - 28 + y, ww, 1) } }
        R(g, "#dfe6fb", 0, gy, W, H); R(g, "#ffffff", 0, gy, W, 2); for (i = 0; i < 40; i++) R(g, "#c0caec", r() * W, gy + 3 + r() * 30, 5, 1)
    }
}
// Pip, a small fox who carries a lantern
var fox = [["......................",".o.o..................",".ooo..................","ooooo.........oo......","kokoo........oooo.....","ooooooooooooooooow....",".wwoooooooooooooww....","...ooooooooooooo......","...owwwwwwwwoo........","...oo.oo...oo.oo......","...kk..kk..kk..kk....."],
           ["......................",".o.o..................",".ooo..........oo......","ooooo........oooo.....","kokoo........oooow....","oooooooooooooooow.....",".wwoooooooooooooo.....","...ooooooooooooo......","...owwwwwwwwoo........","....ooo.....ooo.......","....kkk.....kkk......."]]
function pip(g, x, y, f, dir, t) {
    var m = fox[f], c = { o: "#e2803c", w: "#fff0dc", k: "#3a2430" }
    for (var j = 0; j < m.length; j++) for (var i = 0; i < 22; i++) { var q = m[j][i]; if (q !== "." && q) R(g, c[q], x + (dir < 0 ? i : 21 - i), y + j, 1, 1) }
    var lx = x + (dir < 0 ? -3 : 21); disc(g, "rgba(255,210,110," + (0.14 + 0.05 * Math.sin(t / 3)) + ")", lx + 1, y + 8, 9)
    R(g, "#5a3d28", lx, y + 5, 3, 1); R(g, "#ffd86e", lx, y + 6, 3, 4); R(g, "#fff7d0", lx + 1, y + 7, 1, 2)
}
function spawn(w, W, H) {
    var q = Math.random
    return { x: q() * W, y: w === "forest" ? H * 0.35 + q() * H * 0.45 : q() * H, v: 0.3 + q() * 0.7, p: q() * 6.28, k: q(), age: 0 }
}
function actors(g, W, H, w, ps, t) {
    var gy = ground(H), i
    if (w === "forest") { disc(g, "rgba(255,205,100," + (0.13 + 0.04 * Math.sin(t / 5)) + ")", W * 0.40 + 13, gy - 38, 13); R(g, "#7a5a34", W * 0.40 + 11, gy - 43, 5, 1); R(g, "#ffcf63", W * 0.40 + 11, gy - 42, 5, 7); R(g, "#fff5c8", W * 0.40 + 13, gy - 40, 1, 3) }
    if (w === "cavern") for (i = 0; i < W; i += 9) R(g, "#ffd35a", (i + t * 0.5) % W, gy + 14 + (i % 3), 4, 1)
    if (w === "isles") [[0.36, 0.52, 44], [0.86, 0.55, 40]].forEach(function (q) { var x = W * q[0] + q[2] / 2 - 7; R(g, "#d8f4ff", x, H * q[1] - 3, 5, gy - H * q[1] + 3); for (i = 0; i < 9; i++) R(g, "#86c8ec", x + (i * 2) % 5, H * q[1] + ((i * 13 + t * 2) % (gy - H * q[1])), 1, 5) })
    if (w === "village") for (i = 0; i < 4; i++) for (var s = 0; s < 4; s++) { var a = (t * 0.25 + s * 7) % 28; R(g, "rgba(215,220,245," + 0.4 * (1 - a / 28) + ")", W * (0.07 + i * 0.235) + 28 + Math.sin(a / 5) * 3, gy - 41 - a, 3 + a / 9, 2) }
    if (!known(w)) { ps.forEach(function (p) { p.x += Math.sin(t * 0.04 + p.p) * 0.4; p.y += (w === 'tumble' ? 0.3 : -0.3) * p.v; if (Math.sin(t * 0.1 * p.v + p.p) > -0.3) R(g, { hold: '#ffb050', circle: '#8ff0d8', tumble: '#fff4e8', station: '#5fe8b8', raven: '#c98a4a' }[w], p.x, p.y, 1, 1); if (p.x < -4) p.x = W; if (p.x > W + 4) p.x = -2; if (p.y < -4) p.y = H; if (p.y > H + 4) p.y = -2 }); return }
    ps.forEach(function (p) {
        if (w === "forest") { p.x += Math.sin(t * 0.04 + p.p) * 0.5; p.y += Math.cos(t * 0.05 * p.v + p.p) * 0.35; var b = Math.sin(t * 0.13 * p.v + p.p); if (b > -0.2) { R(g, "rgba(230,255,130,0.22)", p.x - 1, p.y - 1, 3, 3); R(g, b > 0.4 ? "#fbffc0" : "#c4e070", p.x, p.y, 1, 1) } }
        else if (w === "ruins") { if (p.k < 0.3) { var d = p.k < 0.15 ? 1 : -1; p.x += d * p.v * 0.8; var fy = p.y * 0.7 + 10 + Math.sin(t * 0.06 + p.p) * 2, c = p.k < 0.1 ? "#ffb35c" : p.k < 0.2 ? "#f7e27a" : "#e87fa0"; R(g, c, p.x, fy, 6, 3); R(g, c, p.x + 1, fy - 1, 4, 5); R(g, c, p.x + (d > 0 ? -2 : 6), fy - 1 + (t >> 2) % 2, 2, 4); R(g, "#10202c", p.x + (d > 0 ? 4 : 1), fy, 1, 1) } else { p.y -= p.v; p.x += Math.sin(t * 0.1 + p.p) * 0.3; R(g, "rgba(205,250,250,0.7)", p.x, p.y, 2, 2); R(g, "#ffffff", p.x, p.y, 1, 1) } }
        else if (w === "cavern") { p.y -= p.v * 0.9; p.x += Math.sin(t * 0.09 + p.p) * 0.5; R(g, p.k < 0.4 ? "#ffd86e" : "#ff7b30", p.x, p.y, 1, p.k < 0.2 ? 2 : 1) }
        else if (w === "isles") { p.x += p.v * 0.7; p.y += Math.sin(t * 0.07 + p.p) * 0.25; if (p.k < 0.2) { var u = Math.sin(t * 0.5 + p.p) > 0 ? -1 : 1, by = p.y * 0.5 + 8; R(g, "#35506a", p.x, by, 2, 1); R(g, "#35506a", p.x - 2, by + u, 2, 1); R(g, "#35506a", p.x + 2, by + u, 2, 1) } else R(g, p.k < 0.6 ? "#ffffff" : "#ffd0dc", p.x, p.y, 2, 1) }
        else { p.y += p.v * 0.8; p.x += Math.sin(t * 0.05 + p.p) * 0.4; R(g, p.k < 0.5 ? "#ffffff" : "#c9d3f7", p.x, p.y, p.k < 0.25 ? 2 : 1, p.k < 0.25 ? 2 : 1) }
        if (p.x < -8) p.x = W + 6; if (p.x > W + 8) p.x = -6; if (p.y < -4) p.y = H; if (p.y > H + 4) p.y = -2
    })
}
