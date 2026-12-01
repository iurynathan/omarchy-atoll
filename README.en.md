# Omarchy Island

[Português](README.md) · [Español](README.es.md)

A native **omarchy-shell** island built with QML/Quickshell: clock, weather,
MPRIS media, equalizer and notifications in a bar pill. The expanded panel has
Home, World, Agenda and Water. It restarts with the shell, without a Python
runtime, GTK window or separate autostart.

![Bar pill](docs/compact.png)
![Expanded panel](docs/expanded.png)

## Install or update

Requires Omarchy with `omarchy-shell` plugin support:

```bash
omarchy plugin add https://github.com/iurynathan/omarchy-island.git --enable
omarchy plugin update iurynathan.island-settings
omarchy plugin remove iurynathan.island-settings
```

On first open, **Home** prompts you directly inside the island:
- whether to **replace the global Calendar and World clock shortcuts** (`Super+Ctrl+Alt+D` and `Super+Ctrl+Alt+E`) in `~/.config/hypr/bindings.lua` so they toggle Island Agenda and World;
- and, if stock widgets (`omarchy.clock`, `omarchy.weather`, `omarchy.elsewhen`) are still active beside it, offers a **1-click action to center the island and hide them**.

Both options remain reversible anytime under **Settings → General → Omarchy integration** (turning shortcuts off restores Omarchy's defaults). Island data lives outside the plugin directory.

Basic dependencies: Quickshell and Omarchy.
Features use `curl` (weather/iCal), `dbus` (`dbus-monitor`, notifications),
`libsecret` (`secret-tool`, iCal keyring), `pipewire-audio` (`pw-play`, sounds),
`libnotify` (`notify-send`, water actions) and `sound-theme-freedesktop`.
Audio and MPRIS use Quickshell services. Arch's **`cava`** package is optional
for the reactive equalizer.

## Use and configure

- Click or hover over the pill to expand it, depending on your settings.
  Right-click (or `Ctrl+,` while expanded) opens settings. `Esc` closes the panel.
- The panel opens next to the island wherever it sits on the bar and coordinates with native Omarchy bar popouts. Side bars use a compact clock, media, and alert display. In Bar settings, use Tab and Enter to select a piece and the inspector arrows to move it.
- When multiple players are available, choose the source in Home. The choice applies to all monitors for the session and returns to Automatic if the selected player closes.
- Home has clock, forecast, **Up next** event card, **Focus timer**, player, output volume and calendar. World has
  city/time zones with a **-12h to +12h time-travel slider**, relative offset and day/night indicator; Agenda reads iCal; Water has quick-size presets, reminders and two designs.
- Bar settings offer piece order, visibility, bounded spacing, fonts, colors,
  sizes and piece-specific options such as date formats.
- In **Information → Home**, use the arrows to order the seven sections and choose which appear below the time and date. Under **Information → Clock**, search for a city, check its local time and save it. You can rename or remove any of the 12 clocks allowed.
- **Weather:** Home shows the forecast source and data time, with manual refresh and a six-hour outlook. In Information → Weather, search by city name or use automatic location.
- **Layout profiles:** In Bar, save different versions of the bar appearance and arrangement. Import and export those visual settings as JSON.
- **Do Not Disturb:** In Alerts, mute the island for 30 minutes, one hour or until turned off. Omarchy’s Do Not Disturb still applies. Enable Show Do Not Disturb on Home to choose a duration in the panel and see when the timer ends.
- The demo preview shows a selected piece even when disabled, with media and
  notification scenarios. A live bar capture is also available. The demo
  neither controls media nor sends alerts or records water.
- Media settings cover rounded artwork, ignored players, track previews and
  EQ styles. PipeWire output volume stays synchronized with external changes.
- Look has visual color pickers. General has opening animations, hover, tab
  style and language. Automatic language follows Omarchy and defaults to English.
- Alerts includes immediate sample notifications, water/calendar reminders
  and sound tests, without setup or waiting. Do Not Disturb is respected.
- Alerts groups notifications, do not disturb, water and calendar reminders.
  General notifications default to enabled; an explicit saved `false` is honored.
  Track previews may remain enabled separately. Showing them during do not
  disturb requires the explicit Media exception; sounds and other alerts stay muted.

On Home, event days show their calendar colors. Select a day to open its events in Agenda. After a shell restart, Home can recover the last forecast if it is less than 24 hours old. It shows the date and time of the recovered data and skips past hours.

![Settings](docs/settings.png)

The monthly grid stays in view while events scroll. Marked days and calendar names and colors identify where each event belongs. Open an event to see its time, description, and meeting link when available.

- **Next meeting & 1-click pill actions:** Enable the pill alert under Alerts → Agenda and set the lead time. When a meeting link is present, **Join** appears directly inside the pill (and **Copy link** beside Join in Home and Agenda). Water reminders also offer a direct **+250 ml** action in the pill. Sounds and Do Not Disturb follow your settings.
- **Focus timer & smart context:** Start 15m, 25m, or 45m Focus blocks from Home or IPC to track remaining time in the pill while optionally pausing app/water alerts without hiding meeting countdowns. Under Alerts → Notifications, you can enable **automatic Presentation mode** during screen sharing/recording and **pause sounds and water reminders during active microphone calls**.
- **Presentation mode:** Open the island and click the crossed-out eye beside the tabs (or enable automatic capture detection). The pill indicates when the mode is active. Click it again to turn it off. The mode applies on every monitor for the current session and hides content within the island.
- **Failed refresh:** Open the Agenda status to see the reason and when the last refresh succeeded. Previously loaded events remain visible for the current session, with reminders paused for the stale source.

![Next meeting countdown](docs/meeting.png)
![Presentation mode active](docs/presentation.png)

Add up to 10 calendars in Alerts → Calendars. Set a name, color, optional account label, and reminders for each source. Filter by calendar and open events for times and descriptions. Upcoming events default to 7 days, adjustable from 1 to 30.

Agenda accepts HTTPS/webcal iCal links stored through `secret-tool` in the
system keyring, without exposing the URL in JSON or process arguments. It
supports refresh and bounded recurrence expansion; unsupported rules are
marked as partial results. An unlocked keyring is required. **Google and Spotify
OAuth are backlog items**, including Web API playlists and remote devices.
Local players, including Spotify, work through MPRIS.

Settings: `~/.config/linux-island/config.json`. Water state:
`~/.local/state/linux-island/water.json`. `XDG_CONFIG_HOME` and `XDG_STATE_HOME`
are respected. Historical directory names preserve existing data; obsolete
keys are inert. Updating does not require clearing the keyring. Reset everything
requires UI confirmation and does not disconnect the iCal keyring.

```bash
omarchy-shell shell summon iurynathan.island-settings '{"page":"bar"}'
omarchy-shell island toggle home   # home, world, agenda, water
omarchy-shell island show agenda
omarchy-shell island hide
omarchy-shell island focus 25      # 0 or stopFocus stops it
omarchy-shell island drink 250
omarchy restart shell
```

## Development and validation

Runtime: `shell-plugin/`. Local development sync: `./scripts/dev-sync.sh`.
The entire test suite uses Node.js's built-in test runner (`node --test`, with
zero `npm` packages or Python) plus pure QML fixtures executed via Quickshell (`qs -p`):

```bash
node --test                         # run full suite (unit, static contracts, and QML runtime)
node --test tests/unit/*.test.js    # JS models, manifests, i18n, QML safety contracts, and dev-sync (~0.4s)
node --test tests/runtime/*.test.js # isolated Quickshell QML runtime tests with mocked network/keyring/audio
```

QML runtime tests require an Omarchy/Wayland session and use isolated temporary
sandboxes with mocked network, keyring, audio, and Hyprland commands. Back up
settings before manual tests that write them, then restore them. Inspect `grim`
captures; test dragging manually. Decisions and outstanding manual checks are
recorded in [the migration plan](docs/PLANO-PAINEL-CONFIGURACOES.md) (Portuguese).

MIT license: [LICENSE](LICENSE).
