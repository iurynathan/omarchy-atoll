# Changelog

What changed in each Atoll release. The three latest releases also show, in English, Portuguese or Spanish, in **Settings → General → What's new**.

## 1.3.1 · 2026-12-15

- A calendar no longer shows “No iCal calendar connected” for good when the system keyring is still locked as the shell starts. A keyring error now says so, and a saved calendar that is not found is looked up again after 1, 2, 4 and 8 minutes, then every 15 minutes, so it connects once the keyring unlocks. ([#24](https://github.com/iurynathan/omarchy-atoll/pull/24))
- Settings open without an error on Omarchy 4.6.1, and the keyboard works in them again (Esc, arrows). ([#24](https://github.com/iurynathan/omarchy-atoll/pull/24))

## 1.3.0 · 2026-12-08

- Google links open in a calendar's account only after you turn on “Open Google links in this account” for that calendar in Settings → Alerts. Until then, an email saved as the account is only a label and is not sent to Google; copying links with the account needs it on too. ([#22](https://github.com/iurynathan/omarchy-atoll/pull/22))

## 1.2.0 · 2026-12-08

- What's new: this list now shows in Settings → General.
- A calendar that keeps failing to download (a revoked link, for example) is retried after 1, 2, 4 and 8 minutes, then only every 15 minutes, instead of every minute. ([#20](https://github.com/iurynathan/omarchy-atoll/pull/20))
- While a calendar is about to download, its refresh button stays disabled, and a refresh in that moment no longer downloads it twice. ([#19](https://github.com/iurynathan/omarchy-atoll/pull/19))

## 1.1.1 · 2026-12-08

- A meeting within 5 minutes or in progress stays in the pill ahead of app notifications, so Join no longer disappears. ([#13](https://github.com/iurynathan/omarchy-atoll/pull/13))
- When a calendar download fails, it retries on its own after about a minute instead of silencing meeting reminders for up to 15 minutes. ([#14](https://github.com/iurynathan/omarchy-atoll/pull/14))
- Muting the microphone during a call no longer turns call detection off, so “Pause sounds and water during calls” keeps working. ([#15](https://github.com/iurynathan/omarchy-atoll/pull/15))
- World → Simulate time uses each city's offset at the simulated moment, so times across a daylight saving change are right. ([#17](https://github.com/iurynathan/omarchy-atoll/pull/17))

## 1.1.0 · 2026-12-01

- Google links (Meet, Calendar, Docs, Drive) open in the calendar's account when the calendar has an email, with an option to include the account in copied links. ([#10](https://github.com/iurynathan/omarchy-atoll/pull/10))

## 1.0.0 · 2026-11-30

- First release on the Omarchy plugin marketplace: the pill with time, weather, music and alerts, and the panel with Home, World, Agenda and Water.
