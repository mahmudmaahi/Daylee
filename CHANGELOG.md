# Changelog

All notable changes to DayLee are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/). The number after `+` is the build number (Android `versionCode`).

## [1.2.2] - 2026-12-23 (build 5)

### Added
- **Finance guide** — the first visit to the Finance tab now plays a guided coach-mark tour that spotlights the real
  hero, the Wallets / Transfers / Savings tabs and the add button, each with a short bubble. A small **(i)** on every
  finance section reopens its explanation on demand, and the whole tour is replayable from **Settings → Replay the
  finance guide**.

### Changed
- **Welcome tour** opening screen redrawn: the sun-clock mark now plays its sunrise animation inside a soft breathing
  halo, replacing the bordered logo with orbiting feature icons.
- **Finance hero cards** (Home and the Finance tab) now carry an animated cashflow graph — a flowing gold trend line
  with a travelling marker over a faint grid — for a livelier, more financial look.

### Fixed
- **Launcher icon** clock face is now dead-centre in the tile (it previously sat slightly high).

## [1.2.1] - 2026-12-23 (build 4)

### Changed
- **Pull-to-refresh** now pinches and gathers the page toward a grab point at the top and drapes it down in folds —
  a tactile cloth-grab that builds as you drag and springs back on release.
- **Finance hero cards** (Home and the Finance tab) redesigned with a sunrise-over-hills motif tied to the sun-clock
  mark, in place of the plain gradient and lone sun.
- **Prayer cards** themed to the time of day: Home's card and the Prayers hero now show a distinct scene per prayer
  (dawn, day, afternoon, sunset, night) with its own sky, and the countdown sits in a contrast pill so it stays legible.
- **Splash** sun-clock gained a full sunburst, and its clock hands now move gently rather than spinning.

### Fixed
- **Launcher icon** is now the full logo tile with the clock at its true proportion — no light-green border, and the
  clock no longer looks oversized after the launcher's zoom.

## [1.2.0] - 2026-12-22 (build 3)

### Added
- **Memories** — a private, opt-in scrapbook for the days worth remembering. Each memory holds photos and video, a date,
  a category (nine built-in, plus your own with a chosen icon), a location (your current spot or a place searched by name,
  reopenable in Maps), a description, tags, an optional rating and a voice note; a title or a single photo is enough to save.
  A photo-centric home with **On this day**, categories, favorites and a recent feed; browse by **feed** or **calendar**;
  **search** across titles, places, tags and categories; open a memory full-screen to swipe its gallery, play the voice note,
  favorite, share or delete. All media stays in the app's private folder and is cleaned up when a memory is removed.
  Off by default — enable it in the welcome tour or **Settings → Navigation bar**.
- **Voice notes on Tasks** — record a clip on a task, and a one-tap quick-capture that saves a spoken thought as a new task.
- A **Memories** page in the welcome tour, and a Memories toggle on the tour's "Make it yours" step.

### Changed
- Refreshed the look across the app: a calmer ink-and-soft-accent palette, serif display headings, pill buttons and a
  glassier feel, carried through Home, the finance and wishlist screens and the shared widgets.

## [1.1.0] - 2026-12-22 (build 2)

### Refreshed in this build
- **New logo**: a 24-hour arrow ring around a bold "24" (your day, going round) on a green tile, used as the launcher icon,
  splash, lock screen and PDF. The splash redraws it (ring sweeps, dashes tick on) and shows the plain version number.
- **New green theme** for dark and light modes, in the app and in the PDF.
- **Transfers and savings can be edited** (pencil icon on each entry); balances follow.
- **Expense categories can be deleted** (your own ones) in Settings.
- **App lock**: opening the photo picker, a permission dialog or the share sheet no longer locks the app on return;
  a pulled-down notification shade does not count as leaving; one system prompt offers fingerprint/face with the
  phone PIN as fallback; the lock is never switched off silently on phones without a screen lock.
- **Prayer features are a separate switch** from the nav-bar tab, so hiding the tab keeps the Home card and reminders;
  the Prayers page opens with a back arrow when it is not in the bar.
- **Weather**: refresh-location button; a true moon phase (disc and a Moon tile) computed from the lunar cycle.
- **PDF statement** redesigned: gradient cover, summary cards, cycle statement (cash/online), colour-coded tables,
  category and daily charts, page header and footer, tables that break cleanly across pages.
- **Updates** check the repository's `updates/` folder first (drop `daylee-<version>+<build>.apk` in it), then GitHub
  Releases, and show an animated update screen.
- Fixed content hiding behind the floating bar on Settings, Finance, Home and Prayers.
- Fixed filter chips (Today / Upcoming, priorities, lists, months) showing dark text on dark chips, switches that
  were nearly invisible when off, and a text overflow on the Wishlist hint line.

### Added
- **Tasks**: a full to-do section. Due dates and times, reminders (notification at the due time or before it),
  repeating tasks (daily, weekdays, weekly, monthly), priorities, lists (plus your own), a checklist of steps with
  progress, starring, search, swipe to finish or delete with undo, and Today / Upcoming / All / Done views.
  Today's tasks also appear on Home.
- **Wishlist** with photos, videos, product links (title, picture and price are read from the link), price, saved-so-far
  progress, target date and drag-to-reorder priority. A wish can hold **parts and options** (a PC's components, a watch's
  straps); each part has its own price and can be ticked in or out, and the wish shows the combined total.
- **Floating glass navigation bar.** Choose which sections it shows (up to 6) in Settings -> Navigation bar.
  Hiding the Prayers tab only removes it from the bar; prayer features have their own switch (see above).
- **Prayer**: the current prayer is highlighted with a live countdown and progress bar; sunrise and sunset are shown;
  new default method "Islamic Foundation Bangladesh" (Karachi 18 degrees with Hanafi Asr, an approximation: adjust
  minutes per prayer to match the printed timetable).
- **Weather** page in the style of Google / Samsung weather with an animated sky for each condition, hourly and 7-day
  forecast, sun arc and details.
- **Automatic location sync** (every 15 minutes and when you open the app) that refreshes weather and prayer times.
- **In-app updates**: Settings -> App update checks GitHub Releases, downloads and installs the new APK.
- **Export**: choose the month, choose what goes in (allowance, spending, savings), and get a formatted PDF or a CSV.
- **First-run tour** with animated pages (replay from Settings -> About).

### Changed
- Redesigned app look; theme / accent / font / density options removed (the app follows the system light or dark mode).
- Saving a transaction now closes the page; Activity filters apply immediately.
- Expense categories are added only from Settings and cannot be deleted.
- Notifications clear themselves five minutes after their time (prayer pre-alerts when the prayer time arrives).
- Restoring an older backup no longer clears sections the backup does not contain, and keeps the intro tour state.

### Upgrade note
The 1.1.0 APK is signed with the same key as the installed 1.0.0 and has a higher build number, so it installs over it and
keeps your data. Make a backup first anyway (README -> Updating without losing data).

## [1.0.0] - 2026-10-14 (build 1)

First release.

### Added
- **Finance** with cash and online (bank / mobile) wallets, a per-cycle allowance, expenses, income,
  transfers between wallets, savings (set aside / new money / release) and a cycle statement split by cash and online.
- Leftover cash carries over to the next cycle automatically; a helper records the matching online savings.
- **Home dashboard**: left to spend, spent today, daily average, safe-per-day, weather, next prayer, recent activity.
- **Prayer times** calculated offline (several methods, Hanafi / Shafi'i Asr, per-prayer minute offsets),
  per-prayer reminders, and custom reminders (daily, weekly, selected days, monthly, once).
- **Weather** (opt-in, uses your location): temperature, humidity, rain chance, wind.
- **Notifications**: prayer alerts, daily expense reminder, 80 % / 100 % budget alerts.
- Settings: theme, accent colour, font size, density, currency, cycle start day, categories, app lock,
  CSV export, backup & restore, reset.
- In-app version information (Settings → About).
- Animated **splash screen** on a fresh start (not shown when the app is resumed from memory).

### Fixed
- Replaced the previous finance engine with a ledger-based one: online expenses are no longer deducted twice,
  savings can no longer go negative or exceed the money in a wallet, and wallet totals can no longer drift.
- Scheduled notifications now fire (missing Android receivers and R8 rules).
