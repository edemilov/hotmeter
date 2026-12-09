// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
// Replace the four stock System Monitor pie charts on one panel with Hot Meters and
// spread them around the clock: [spacer] GPU MEM clock CPU CPU-TEMP [weather ...]
// Run (PANEL = the panel id, see README):  qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(sed s/__PANEL__/$PANEL/ apply-panel.js)"
var P = panelById(__PANEL__);
var out = "";
var metrics = {
  "GPU":             { face: "equalizer", sensor: "gpu/gpu0/usage",              color: "240,170,90",  suffix: "%", unit: "%" },
  "Memory Usage":    { face: "matrix",    sensor: "memory/physical/usedPercent", color: "61,174,233",  suffix: "%", unit: "%" },
  "CPU":             { face: "equalizer", sensor: "cpu/all/usage",               color: "120,190,140", suffix: "%", unit: "%" },
  "CPU Temperature": { face: "matrix",    sensor: "cpu/all/maximumTemperature",  color: "230,110,110", suffix: "°", unit: " °C" }
};
function sorted() { var w = P.widgets(); w.sort(function (a, b) { return a.index - b.index; }); return w; }

// 1. find the stock monitors by title, and the clock
var stock = {}, clock = null, ws = sorted();
for (var i = 0; i < ws.length; i++) {
  var w = ws[i];
  if (w.type.indexOf("org.kde.plasma.systemmonitor") === 0) {
    w.currentConfigGroup = ["Appearance"];
    var t = w.readConfig("title", "");
    if (metrics[t]) stock[t] = w;
  }
  if (w.type === "org.kde.plasma.digitalclock") clock = w;
}
if (!clock) { print("no clock on panel, abort"); }
else {
  // 2. add hot meters
  var hm = {};
  for (var name in metrics) {
    var m = metrics[name];
    var h = P.addWidget("org.edemilov.hotmeter");
    h.currentConfigGroup = ["General"];
    h.writeConfig("label", name); h.writeConfig("sensorId", m.sensor); h.writeConfig("baseColor", m.color);
    h.writeConfig("face", m.face); h.writeConfig("suffix", m.suffix); h.writeConfig("tooltipUnit", m.unit);
    hm[name] = h; out += name + "=" + h.id + " ";
  }
  // 3. remove the stock monitors (this panel only); removal is deferred, so remember the ids
  var gone = [];
  for (var s in stock) { out += "removed " + s + "(" + stock[s].id + ") "; gone.push(stock[s].id); stock[s].remove(); }
  // 4. order: everything as before, GPU MEM right before the clock, CPU TEMP right after it
  var newIds = [];
  var cur = sorted();
  var mine = [hm["GPU"].id, hm["Memory Usage"].id, hm["CPU"].id, hm["CPU Temperature"].id];
  for (var i = 0; i < cur.length; i++) {
    var id = cur[i].id;
    if (mine.indexOf(id) >= 0 || gone.indexOf(id) >= 0) continue;
    if (id === clock.id) { newIds.push(mine[0], mine[1], id, mine[2], mine[3]); }
    else newIds.push(id);
  }
  var byId = {}; for (var i = 0; i < cur.length; i++) byId[cur[i].id] = cur[i];
  for (var i = 0; i < newIds.length; i++) byId[newIds[i]].index = i;
  // check, and fix single stragglers (moving one widget can shift its neighbours)
  for (var pass = 0; pass < 3; pass++)
    for (var i = 0; i < newIds.length; i++) if (byId[newIds[i]].index !== i) byId[newIds[i]].index = i;
  out += "\norder=" + newIds.join(";");
  print(out);
}
