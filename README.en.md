# Atoll

[![CI](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml/badge.svg)](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml) [![CodeQL](https://github.com/iurynathan/omarchy-atoll/actions/workflows/codeql.yml/badge.svg)](https://github.com/iurynathan/omarchy-atoll/actions/workflows/codeql.yml)

[Português](README.md) · [Español](README.es.md)

Atoll is a dynamic island for the [Omarchy](https://omarchy.org) bar. The pill shows the
time, weather, music and alerts; open it and it becomes a panel with Home, World,
Agenda and Water. It is a native `omarchy-shell` plugin written in QML: it
restarts with the shell, follows the active theme and runs no separate process.

![Bar pill](docs/compact.png)

<p>
  <img src="docs/expanded.png" alt="Home" width="32%">
  <img src="docs/agenda.png" alt="Agenda" width="32%">
  <img src="docs/world.png" alt="World" width="32%">
</p>

Screenshots are in Portuguese; the island also speaks English and Spanish.

## Install

Requires Omarchy with `omarchy-shell` and plugin support.

```bash
omarchy plugin add https://github.com/iurynathan/omarchy-atoll.git --enable
```

To update or remove:

```bash
omarchy plugin update iurynathan.atoll
omarchy plugin remove iurynathan.atoll
```

If you installed the earlier version, called Omarchy Island
(`iurynathan.island-settings`), switch with the commands below. Preferences,
water history and calendars are kept, and the Omarchy shortcuts update by
themselves.

```bash
omarchy plugin remove iurynathan.island-settings
omarchy plugin add https://github.com/iurynathan/omarchy-atoll.git --enable
```

The first time you open Home, it offers two integrations. Both can be undone in
**Settings → General → Omarchy integration**:

- point the Calendar (`Super+Ctrl+Alt+D`) and World clock (`Super+Ctrl+Alt+E`)
  shortcuts at the island's Agenda and World;
- center the island and hide the stock clock, weather and time zone widgets.

It uses `curl` (weather and iCal), `libsecret` (keyring), `pipewire-audio`
(sounds) and `libnotify` (water notifications). Optional: `cava` for the reactive
equalizer and `sound-theme-freedesktop` for alert sounds.

## What the island does

**Pill.** Shows the pieces you pick: time, date, weather, cover, track, controls,
equalizer, volume. Alerts appear in it at three levels: calm (music, focus),
attention (a meeting within 5 minutes, a water reminder) and now (a meeting in
progress). When the meeting has a link, **Join** sits right in the pill; on a
water reminder, one button logs a glass without opening anything.

![Countdown to the next meeting](docs/meeting.png)

**Home.** What matters now comes first: a meeting within 30 minutes or an active
focus block moves to the top and stands out. Below are weather, music, Do not
disturb and the current week with the days that have events.

**World.** Up to 12 cities, with the time difference and a slider to try another
time (−12 h to +12 h).

**Agenda.** Up to 10 iCal calendars (Google, Outlook, iCloud). The link lives in
the system keyring, never in the config file. Shows the month, upcoming events,
a calendar filter, event details and the meeting link.

**Water.** Daily goal, quick doses, undo of the last dose and reminders within a
time window.

<p>
  <img src="docs/water.png" alt="Water" width="49%">
  <img src="docs/presentation.png" alt="Presentation mode" width="49%">
</p>

**Presentation mode.** The crossed-out eye button in the panel hides the island's
events, notifications and music on every monitor. It can turn on by itself while
you share or record the screen (Alerts → Notifications).

## Settings

Right-click the pill, use the panel's gear or press `Ctrl+,`.

![Settings](docs/settings.png)

| Tab | What it holds |
|---|---|
| Bar | piece order, per-piece options, layout profiles, live preview |
| Media | equalizer style, cover, ignored players, track preview |
| Appearance | colors, font and size |
| Information | clock, cities, weather, calendar and the order of Home blocks |
| Alerts | calendars, notifications, Do not disturb, water and agenda, with test buttons |
| General | opening, hover, tabs, Omarchy integration, language and restore defaults |

Actions that erase something (reset layout, piece, city, today's water,
everything) ask for a second click.

## Mouse and keyboard

| Where | Action |
|---|---|
| Pill | click opens the panel · middle button plays/pauses · wheel sets the volume · right-click opens Settings |
| Panel | `1`–`4` or `←`/`→` switch tabs · `Ctrl+,` opens Settings · `Esc` closes |
| Settings | `1`–`6` switch tabs · `PgUp`/`PgDn` scroll · `Esc` closes |

When hover opens the panel, it does not take the keyboard from whoever is typing;
a click inside it hands the keyboard to the panel.

From the command line:

```bash
omarchy-shell atoll show agenda     # home, world, agenda, water
omarchy-shell atoll toggle home
omarchy-shell atoll hide
omarchy-shell atoll settings alerts # bar, media, look, information, alerts, general
omarchy-shell atoll focus 25        # 0 stops it
omarchy-shell atoll drink 250
```

## Security

Every push and PR goes through [CI](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml):

- Omarchy's official validator (`omarchy plugin validate`), the same one `omarchy plugin add` runs;
- unit and contract tests, including a security contract;
- a secret scan of the whole history (Gitleaks), code and workflow analysis (CodeQL and zizmor) and ShellCheck.

The security contract ([tests/unit/security_contracts.test.js](tests/unit/security_contracts.test.js)) fails CI if the plugin:

- runs a program outside the known list, or runs anything through a shell;
- reaches any address other than `api.open-meteo.com`, `geocoding-api.open-meteo.com` or `ipwho.is`, or uses HTTP without TLS;
- opens a link without the filter that only accepts `https://`;
- ships symlinks, binaries or executable files.

The plugin has no third-party dependencies. iCal links stay in the system
keyring and reach `curl` through standard input, never as an argument.

## Data

| File | Contents |
|---|---|
| `~/.config/linux-island/config.json` | preferences |
| `~/.local/state/linux-island/water.json` | today's water intake |
| `~/.cache/linux-island/` | last forecast and location |
| system keyring | iCal links |

`XDG_CONFIG_HOME`, `XDG_STATE_HOME` and `XDG_CACHE_HOME` are respected. The
`linux-island` name comes from the original project and was kept to preserve data.

## Development

The code lives in `shell-plugin/`. To try a change on your desktop:

```bash
./scripts/dev-sync.sh
```

Tests use only the Node.js runner and Quickshell, with no `npm` dependencies:

```bash
node --test tests/unit/*.test.js                 # models, contracts and i18n
node --test --test-concurrency=1 tests/runtime/  # QML components in Quickshell
```

Runtime tests need an Omarchy Wayland session and run in temporary directories,
without touching your data.

## Credits and license

Started as [linux-island](https://github.com/mrlazarias/linux-island) by Murilo
Azarias. MIT license: [LICENSE](LICENSE).
