// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
// Live rollback without restarting plasmashell: remove the Hot Meters from one panel and
// put the four stock System Monitor pie charts back right after the pager, as before.
// Run (PANEL = the panel id, see README):  qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(sed s/__PANEL__/$PANEL/ rollback-panel.js)"
// (The exact way back is the appletsrc backup; see README.)
var P = panelById(__PANEL__);
var stock = [
  { plugin: "org.kde.plasma.systemmonitor",        title: "GPU",             sensor: "gpu/gpu0/usage",             total: "gpu/gpu0/usage",              low: '["gpu/gpu0/usedVram","gpu/gpu0/coreFrequency"]', color: "240,170,90" },
  { plugin: "org.kde.plasma.systemmonitor.memory", title: "Memory Usage",    sensor: "memory/physical/used",       total: "memory/physical/usedPercent", low: '["memory/physical/total"]',                     color: "61,174,233" },
  { plugin: "org.kde.plasma.systemmonitor.cpu",    title: "CPU",             sensor: "cpu/all/usage",              total: "cpu/all/usage",               low: '["cpu/all/averageFrequency"]',                  color: "120,190,140" },
  { plugin: "org.kde.plasma.systemmonitor",        title: "CPU Temperature", sensor: "cpu/all/maximumTemperature", total: "cpu/all/maximumTemperature",  low: '["gpu/gpu0/temperature"]',                      color: "230,110,110", temp: true }
];
var out = "", ws = P.widgets(), pager = null;
for (var i = 0; i < ws.length; i++) {
  if (ws[i].type === "org.edemilov.hotmeter") { out += "removed " + ws[i].id + " "; ws[i].remove(); }
  else if (ws[i].type === "org.kde.plasma.pager") pager = ws[i];
}
var added = [];
for (var i = 0; i < stock.length; i++) {
  var s = stock[i], w = P.addWidget(s.plugin);
  w.currentConfigGroup = ["Appearance"]; w.writeConfig("chartFace", "org.kde.ksysguard.piechart"); w.writeConfig("title", s.title);
  w.currentConfigGroup = ["SensorColors"]; w.writeConfig(s.sensor, s.color);
  w.currentConfigGroup = ["Sensors"];
  w.writeConfig("highPrioritySensorIds", '["' + s.sensor + '"]'); w.writeConfig("lowPrioritySensorIds", s.low); w.writeConfig("totalSensors", '["' + s.total + '"]');
  if (s.temp) {
    w.currentConfigGroup = ["FaceConfig"]; w.writeConfig("rangeAuto", false); w.writeConfig("rangeFrom", 0); w.writeConfig("rangeTo", 100);
    w.currentConfigGroup = ["org.kde.ksysguard.piechart", "General"]; w.writeConfig("rangeAuto", false); w.writeConfig("rangeFrom", 0); w.writeConfig("rangeTo", 100);
  }
  added.push(w);
}
var cur = P.widgets(); cur.sort(function (a, b) { return a.index - b.index; });
var order = [];
for (var i = 0; i < cur.length; i++) {
  if (added.indexOf(cur[i]) >= 0) continue;
  order.push(cur[i]);
  if (pager && cur[i].id === pager.id) for (var k = 0; k < added.length; k++) order.push(added[k]);
}
for (var i = 0; i < order.length; i++) order[i].index = i;
print(out + "re-added stock monitors");
