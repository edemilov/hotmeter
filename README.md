# Hot Meter (KDE Plasma 6 panel widget)

![Hot Meter: calm, glow and fire on all four faces](screenshots/desktop-faces-calm-glow-fire.png)

A small panel meter for one system sensor (CPU, GPU, memory, temperature, or any other
ksystemstats sensor). It stays quiet while the value is normal, starts to **glow** from 70
and **burns** from 90. Add it once per metric; each instance has its own sensor, colour and face.

| State | When (default) | What you see |
|---|---|---|
| calm | below 70 | plain face, nothing animates |
| glow | 70 to 90 | soft halo that grows with the value, colour shifts to amber, slow pulse |
| fire | 90 and up | flames / embers, fast red-orange pulse |

Hysteresis 3 points (glow ends below 67, fire ends below 87), so it does not flicker at
the thresholds.

## Faces

Pick per instance in the settings (Face):

- **Ring**: ring + number inside. Fire: flames lick off the ring.
- **VU bar**: LED segments from the bottom, green -> amber -> red. Fire: top lit segments flash, flames rise off the bar.
- **Matrix dots**: 5 x 6 dot grid filled from the bottom. Glow: dots turn amber with a halo. Fire: lit dots flicker like embers, sparks fly.
- **Equalizer**: last 30 s of load as bars (sampled once a second, only while visible), newest on the right with a small bounce. Fire: flames over the recent bars.

Ring draws the number inside; the other faces show it in a column on the right
(switch off with "Number"). The tooltip always has the full name and value.

### Screenshots

| | |
|---|---|
| All faces, calm (40) | ![calm](screenshots/desktop-faces-calm-40.png) |
| All faces, glow (80) | ![glow](screenshots/desktop-faces-glow-80.png) |
| All faces, fire (95) | ![fire](screenshots/desktop-faces-fire-95.png) |
| Real CPU load (equalizer history while it burns and cools down) | ![load](screenshots/desktop-real-cpu-load-16x-yes.png) |
| Panel before (no meters) | ![before](screenshots/desktop-panel-clock-before.png) |
| Panel after (four meters around the clock) | ![after](screenshots/desktop-panel-spread-around-clock.png) |

## Requirements

- KDE Plasma 6 (Plasma API 6.0 or newer), Qt 6 with QtQuick Particles and QtQuick Effects
  (part of a normal Plasma 6 install).
- `ksystemstats` running (it is what the stock System Monitor widgets use). The widget reads
  sensors through `org.kde.ksysguard.sensors`.
- A panel. The widget is made for horizontal panels around 24 to 48 px high.

### Sensor names

Any ksystemstats sensor id works. Common ones:

| Metric | Sensor id |
|---|---|
| CPU usage | `cpu/all/usage` |
| CPU temperature | `cpu/all/maximumTemperature` |
| Memory used (%) | `memory/physical/usedPercent` |
| GPU usage | `gpu/gpu0/usage` |
| GPU temperature | `gpu/gpu0/temperature` |

**GPU sensor names depend on your GPU and driver.** `gpu/gpu0/...` is the first GPU; on a
laptop with two GPUs the one you care about may be `gpu/gpu1/...`, and some drivers do not
report usage at all. List what your machine has:

```bash
kstatsviewer --list | grep '^gpu/'
```

Then put the id into the widget settings (**Sensor id**). The **Preset** list in the settings
fills in the common ones for you.

## Install

From a clone of this repository:

```bash
# plain install (copies the widget into ~/.local/share/plasma/plasmoids/)
kpackagetool6 --type Plasma/Applet --install <path-to-hotmeter>
# later updates
kpackagetool6 --type Plasma/Applet --upgrade <path-to-hotmeter>
```

Or, for development, link the folder instead of copying it:

```bash
<path-to-hotmeter>/install.sh          # symlink ~/.local/share/plasma/plasmoids/org.edemilov.hotmeter -> the repo
<path-to-hotmeter>/install.sh --copy   # plain copy with rsync instead
```

Then right click the panel > **Add Widgets...** > search "Hot Meter", once per metric.

### Optional: replace the stock System Monitor pie charts in one go

`tools/apply-panel.js` adds four Hot Meters to one panel, spread around the clock
(`GPU MEM clock CPU CPU-TEMP`), and removes the stock System Monitor widgets titled "GPU",
"Memory Usage", "CPU" and "CPU Temperature" from that panel if they are there. It needs a
digital clock on that panel. Check the GPU sensor id afterwards (see "Sensor names").

Find the panel id first:

```bash
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
  'panels().forEach(function(p){print(p.id+" "+p.location+"\n")})'
```

Back up the panel config, then apply:

```bash
cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc ~/.config/plasma-org.kde.plasma.desktop-appletsrc.bak-$(date +%Y%m%d)-before-hotmeter
cd <path-to-hotmeter>/tools
PANEL=<panel-id>
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(sed s/__PANEL__/$PANEL/ apply-panel.js)"
```

`tools/remote-rollout.sh <host> <panel-id> [remote-repo-path]` is an example that does the
same on another machine over ssh (backup, `install.sh`, apply, screenshot). It expects the
repo at the same path on both machines (for example a shared network folder) unless you give
the remote path.

## Configuration

Right click a meter > **Configure Hot Meter...**

| Setting | Default | What it does |
|---|---|---|
| Preset | | fills sensor, name, unit, colour and face for common metrics |
| Sensor id | `cpu/all/usage` | which ksystemstats sensor to show |
| Name (tooltip) | CPU | full name in the tooltip |
| Suffix in ring / Unit in tooltip | `%` | e.g. `°` and ` °C` for temperatures |
| Face | Ring | Ring, VU bar, Matrix dots, Equalizer |
| Number | on | number column next to the bar, dot and equalizer faces |
| Ring colour | green | base colour in calm |
| Glow from / Fire from | 70 / 90 | thresholds on the 0 to 100 scale |
| Hysteresis | 3 | how far below a threshold the value must drop to leave that state |
| Full ring at | 100 | the value that fills the face (100 for percent and for °C) |
| Demo mode / Demo value | off / 95 | show a fixed value instead of the sensor (for screenshots and testing the effects) |

## Known limits

- **Fire costs CPU.** Calm costs about the same as the stock pie charts (nothing animates,
  only sensor updates). Glow runs a 12 fps pulse, fire a 25 fps pulse plus QtQuick Particles
  flames, and particles render at the monitor refresh rate while they burn. On a 165 Hz
  screen one burning meter cost plasmashell about 6 to 7 % of one CPU core; at 60 Hz it is
  lower. Flames are loaded only while burning and while the panel is visible.
  If that matters, raise "Fire from" or use 100.
- **Panel size.** Made for horizontal panels; on very thin panels (below about 24 px) the
  number column and the flames get cramped. Vertical panels are not tuned.
- **Flames stay inside the widget** (the panel clips anything outside it).
- **QML is cached** by a running plasmashell: after editing the code, run
  `tools/dev-reload.sh [panel-id]` (bumps a hidden setting so the meters load fresh QML) or
  restart plasmashell (`plasmashell --replace &`).
- GPU sensors: see "Sensor names" above.

## Adding a face

A face is one QML file in `contents/ui/faces/`; the contract and how to register a new one are
in `contents/ui/faces/FACES.txt`. Rule: nothing may animate in calm; use the host's throttled
pulse or a Timer gated on the state, never a looping QML Animation (it re-renders the whole
panel at the monitor refresh rate).

## Uninstall

Remove the meters from the panel (right click > Remove), then:

```bash
kpackagetool6 --type Plasma/Applet --remove org.edemilov.hotmeter
# or, after install.sh (symlink): rm ~/.local/share/plasma/plasmoids/org.edemilov.hotmeter
```

### Put the stock pie charts back

Exact old panel, from the backup made before `apply-panel.js`:

```bash
kquitapp6 plasmashell
cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc.bak-<date>-before-hotmeter ~/.config/plasma-org.kde.plasma.desktop-appletsrc
kstart plasmashell
```

Without a restart: `tools/rollback-panel.js` (run like `apply-panel.js`) removes the meters
from that panel and adds the four stock pie charts back after the pager.

## Authorship

Written by Emil Emilov, with AI coding assistants doing a large part of the code under his
direction and review.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE) for the full GNU General Public License version 2;
each source file carries an SPDX header. You may use, change and share it under version 2 of
that license or (at your option) any later version.
