<div align="center">

<img src="assets/images/logo.png" alt="DayLee logo" width="96" />

# DayLee

**A private, offline-first daily companion: track every taka, finish your tasks, never miss a prayer, plan your wishes, keep your memories, check the weather.**

[![Flutter](https://img.shields.io/badge/Flutter-3.35-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/platform-Android-3DDC84)](#getting-started)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.2.2-059669)](CHANGELOG.md)

</div>

DayLee keeps your money, your prayer times and your day in one small app. Everything is stored on your phone —
there is no account, no server and no tracking.

## A guided welcome

A short animated tour introduces each part of the app on first run — and you can replay it any time from **Settings → Replay the welcome tour**.

<p>
  <img src="docs/screenshots/01-welcome.jpg" width="150" /> <img src="docs/screenshots/02-money-intro.jpg" width="150" /> <img src="docs/screenshots/03-prayer-intro.jpg" width="150" /> <img src="docs/screenshots/04-weather-intro.jpg" width="150" /> <img src="docs/screenshots/05-wishlist-intro.jpg" width="150" /> <img src="docs/screenshots/06-memories-intro.jpg" width="150" />
</p>

## Features

### 💰 Finance built around how money really moves
- **Cash + online wallets** (bank accounts, mobile wallets) with live balances.
- **Budget cycles** that start on any day you choose (default the 25th). Set the cycle's **allowance** once, split into cash and online.
- **Automatic carry-over**: leftover cash flows into the next cycle, and a one-tap helper records the matching online money as savings.
- **Move money between your wallets** (for example swap online money for a friend's cash) without it counting as spending.
- **Savings** that are kept out of what you can spend: *set aside*, *add new money*, *release*. Transfers and savings entries can be **edited** later and every balance follows. Overspending dips into savings only when needed, and says so.
- **Cycle statement** (brought forward → received → spent → left) split by cash and online, daily spending chart, category breakdown, filters.
- Safe-to-spend per day, daily average, and 80 % / 100 % **budget alerts**.
- **Export** any month (or several) as a professionally formatted **PDF** (cover, summary cards, cycle statement, category and daily charts, colour-coded tables) or CSV, choosing whether to include allowance, spending and savings. Leave savings out and no savings figure appears anywhere, so you can show a parent the spending only.
- Custom expense categories can be added and deleted. JSON backup & restore.

### ✅ Tasks
- Due dates and times, **reminders**, **repeating** tasks (daily, weekdays, weekly, monthly), priorities and your own lists.
- A **checklist** inside each task with progress, starring, search, swipe to finish or delete (with undo).
- **Voice notes**: record a quick clip on a task, or use the one-tap quick-capture to save a thought as a new task.
- Today / Upcoming / All / Done views, a daily progress ring, and a Today card on Home.

### 🎁 Wishlist
- Wishes with **photos, videos, a product link** (title, picture and price are fetched from the link) and a price.
- **Drag to set priority**, a tier (Must have / Want / Someday), saved-so-far progress and a target date with a per-day amount.
- **Parts and options**: a PC wish can hold CPU, GPU, case…; a watch can hold straps. Every part has its own price and can be ticked in or out; the main list shows the total.
- "Affordable now" hint from your free money, and mark-as-bought that can record the expense.

### 📸 Memories (opt-in)
A private scrapbook for the days worth remembering. Each memory can hold **photos and video**, the **date**, a **category**
(Food, Travel, Events, Social, Shopping, Education, Daily Life, Entertainment, Others — plus your own, with a chosen icon),
a **location** (use your current spot or search a place by name, and open it later in Maps), a **description**, **tags**,
an optional **rating** and a **voice note** — only a title or a photo is needed to save.
- A photo-centric home with **On this day**, categories, favorites and a recent feed.
- Browse by **feed** or **calendar**, and **search** across titles, places, tags and categories.
- Open a memory full-screen: swipe the gallery, play the voice note, toggle a favorite, and **share** it.
- Everything stays on your phone; media lives in the app's private folder and is cleaned up when a memory is deleted.
- Off by default — turn it on in the welcome tour or **Settings → Navigation bar**.

### 🕌 Prayer
- **Offline prayer times** for your location (Karachi, MWL, Egyptian, Umm al-Qura, ISNA, Singapore, Turkey; Hanafi or Shafi'i Asr).
- The **current prayer is highlighted** with a live countdown and progress bar; **sunrise and sunset** are shown.
- Default method **Islamic Foundation Bangladesh** (Karachi 18°, Hanafi Asr). It is an approximation of the printed timetable; use the per-prayer minute adjustments to match it exactly.
- Per-prayer **reminders** (before and at the time) and per-prayer **minute adjustments** to follow your local masjid.
- **Custom reminders**: daily, weekly, selected days, monthly or once (jamaat, Tahajjud, Quran…).
- A health card tells you when notifications or exact alarms are blocked.

### 🌤️ Weather (opt-in)
A Google/Samsung-style page with an animated sky for each condition, hourly and 7-day forecast, sun arc, UV, pressure and an accurate **moon phase**. Location **syncs automatically** and refreshes weather and prayer times when you move; a button next to the place name refreshes it on demand.

### 🏠 Home dashboard & more
Left-to-spend hero, today's numbers, weather, prayer, tasks, quick actions and recent activity in a modern design with a
**floating glass navigation bar**. You choose which sections the bar shows (max 6) in Settings: a non-Muslim user can simply
turn the Prayers tab off; a separate *Prayer features* switch decides whether prayer times and reminders exist at all, so you can keep the Home prayer card without a tab. Follows the system light/dark mode. A first-run **animated tour**, an **app lock** (fingerprint / face with your phone PIN as fallback; it does not re-lock when you return from the photo picker or a permission dialog), currency symbol.

## Privacy

- All data lives in local storage on your device. Nothing is uploaded.
- Location is **off by default** and only used for weather and prayer times; it never leaves the phone except as
  coordinates sent to the weather service below.
- Network calls (only when location is enabled): [Open-Meteo](https://open-meteo.com) for weather and
  [BigDataCloud](https://www.bigdatacloud.com) for the city name.
- Tagging a memory with a place sends only the coordinates or the words you type: [BigDataCloud](https://www.bigdatacloud.com)
  turns your current spot into a place name, and [OpenStreetMap Nominatim](https://nominatim.org) answers a place search.
- Checking for updates contacts the GitHub API (the repository's `updates/` folder and its Releases) only when you tap *Check*, and adding a product link to
  a wish fetches that page to read its title, picture and price.

## Getting started

### Install the APK (Android)
Download the latest `daylee-<version>.apk` from the [Releases](https://github.com/mahmudmaahi/Daylee/releases) page (or the `updates/` folder), open it on your Android phone and
allow "Install unknown apps" when asked. The installed version is shown in **Settings → About**.

### Updating without losing data
From 1.1.0 onwards the app updates itself: **Settings → App update → Check**, then *Update*. It downloads the new APK and
Android installs it over the old one, **keeping all your data**. This works because every release is signed with the same key
and has a higher build number.

**Coming from 1.0.0.** The 1.0.0 APK in `dist/` was signed with this computer's Android debug key, and the 1.1.0 APK built
here uses the **same key**, so you can simply open `daylee-1.1.0+2.apk` and tap *Update*. Your data stays. If Android instead
says the app "conflicts with an existing package" (the installed copy came from a different build machine, e.g. a GitHub
Actions APK), nothing was changed; do this once:

1. In the **old** app: Settings → Backup & Restore → **Create Backup Now** and keep the `.json` file safe.
2. Uninstall the old app, install 1.1.0.
3. Finish the intro, then Settings → Backup & Restore → **Restore From Backup File**.

Wishlist photos/videos are not part of the backup file. **Always make a backup before updating.**

### Build from source
Requirements: [Flutter](https://docs.flutter.dev/get-started/install) 3.35+, JDK 17, Android SDK (for Android builds).

```bash
git clone https://github.com/mahmudmaahi/Daylee.git
cd Daylee
flutter pub get
flutter run                 # debug on a connected device / emulator
flutter test                # unit tests
flutter analyze
```

#### Release APK
```bash
# one command: builds, then copies to dist/daylee-<version>+<build>.apk
./tool/build_apk.sh          # macOS / Linux / Git Bash
./tool/build_apk.ps1         # Windows PowerShell
```

Releases are signed with the key in `android/key.properties` if it exists, otherwise with `~/.android/debug.keystore`.
**Android only updates an app in place when the new APK has the same signing key and a higher build number**, so pick one key
and keep using it. The 1.0.0 and 1.1.0 releases use the debug keystore of the build computer: **back up
`~/.android/debug.keystore` (it is the identity of your installed app).** To use a dedicated key instead, create a keystore and
`android/key.properties` (both git-ignored), but note that switching keys later needs the backup/restore steps above:

```properties
storePassword=…
keyPassword=…
keyAlias=daylee
storeFile=app/daylee-release.jks
```

#### Signing in GitHub Actions
GitHub Actions starts from a blank machine, so unless it is given your key its APKs get a random debug key and **cannot update
an app installed from your local build**. The workflow in `.github/workflows/build-apk.yml` signs with your key when these
repository secrets exist (Settings → Secrets and variables → Actions); for the 1.0.0 → 1.1.0 line use the debug keystore
(`~/.android/debug.keystore`, alias `androiddebugkey`, password `android`):

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the keystore, base64-encoded (`base64 -w0 debug.keystore`, or on Windows `[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\.android\debug.keystore"))`) |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password (`android` for the debug keystore) |
| `ANDROID_KEY_ALIAS` | the key alias (`androiddebugkey` for the debug keystore, or `daylee`) |

#### Publishing a release (the one reliable way)

The in-app updater looks at **GitHub Releases** — binaries live there, outside git, so the `*.apk` gitignore never gets in
the way. Publish with a tag and let CI do the rest:

```bash
# 1. bump the version (also writes a CHANGELOG stub)
dart run tool/bump_version.dart patch      # 1.2.0+3 -> 1.2.1+4

# 2. commit, then tag and push the tag
git commit -am "DayLee v1.2.1"
git tag v1.2.1
git push && git push origin v1.2.1          # the tag is what triggers the build
```

Pushing a `v*` tag runs [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml): it builds the signed APK,
names it `daylee-<version>.apk`, and attaches it to a GitHub Release for that tag. Every phone sees it the next time it
checks (Settings → *Check for updates*, or the automatic once-a-day check); Android then shows its own "Update" confirmation
and the app's data is kept.

> **Do not commit APKs to an `updates/` folder.** `*.apk` is git-ignored, so such a commit is silently dropped and the
> updater finds nothing — this is why earlier builds never updated in place. GitHub Releases are the single source of truth.

**First release on a new key:** if phones currently run a *debug-signed* build and your release is signed with
`daylee-release.jks`, Android treats it as a different app and blocks the in-place update **once**. Users uninstall and
reinstall that first release-signed version; after that, every tagged release updates in place automatically.

## Versioning

The version lives in one place — `version:` in [`pubspec.yaml`](pubspec.yaml) (`1.2.1+4` = name `1.2.1`, build `4`). The build number must go up with every release or Android will refuse the update.

```bash
dart run tool/bump_version.dart patch   # 1.0.0+1 -> 1.0.1+2  (also adds a CHANGELOG stub)
dart run tool/bump_version.dart minor   # 1.0.1+2 -> 1.1.0+3
dart run tool/bump_version.dart major   # 1.1.0+3 -> 2.0.0+4
dart run tool/bump_version.dart build   # only increments the build number
```

[Semantic Versioning](https://semver.org) is used and changes are listed in [CHANGELOG.md](CHANGELOG.md).
The app reads its own version at runtime, so **Settings → About** always matches the APK you installed.

## Architecture

Feature-first Flutter app using **GetX** (state, routing, DI) and **Hive** (local database).

```
lib/
├── main.dart                  # start-up: storage, ledger migration, notifications
├── app.dart                   # GetMaterialApp, theme, app lock
├── core/                      # theme, router, constants, utils, bootstrap, app_info
├── common/widgets/            # shared widgets (cards, sheets, nav, header)
├── data/
│   ├── repositories/          # money_repository (ledger), prayer_repository
│   └── services/              # storage, hive, notifications, prayer times,
│                              # location, weather, categories
└── features/
    ├── shell/                 # floating nav bar + tab host
    ├── onboarding/            # first-run tour
    ├── dashboard/             # home
    ├── money_management/      # wallets, transactions, transfers, savings
    ├── prayer_reminder/       # prayer times + custom reminders
    ├── profile/               # settings, backup, export, updates, about
    ├── security/              # app lock
    ├── tasks/                 # to-dos, reminders, repeats, checklists, voice notes
    ├── memories/              # scrapbook: photos, places, calendar, voice
    ├── weather/               # weather page + animated skies
    └── wishlist/              # wishes, parts/options, media
tool/                          # bump_version, build_apk, make_icons (logo + launcher icons)
test/                          # ledger, tasks, moon phase, PDF export and splash tests
```

### The finance ledger
Wallet balances and savings are **never stored as editable numbers**. They are derived from the list of transactions,
transfers and savings entries, so edits and deletes cannot make the books drift. Every write is validated on a candidate
copy (no wallet below zero, savings never above the money in the wallet) before it is saved. A cycle always satisfies
`left = brought forward + received − spent ± moves ± savings ± corrections`, separately for cash and online.

## Contributing

[Issues](https://github.com/mahmudmaahi/Daylee/issues) and pull requests are welcome.

1. Fork the repository and create a branch (`git checkout -b feature/my-idea`).
2. Run `flutter analyze` and `flutter test` — both must pass.
3. Describe user-visible changes in `CHANGELOG.md` and open a pull request.

## License & credit

DayLee is open source under the [Apache License 2.0](LICENSE). You are free to use, modify, fork and distribute it,
including commercially, as long as you:

- keep the license and the [NOTICE](NOTICE) file (credit to the original authors), and
- mark the files you changed.

If you build something on top of DayLee, a link back to this repository is appreciated.
