# DayLee — Memories: Design Proposal

_A personal digital scrapbook: save everyday experiences (places, food, events,
moments) with photos, video, location, notes, tags, rating and voice — and
revisit them later. Private by default, fast to capture, photo-centric._

Not a people-profile system, social network, or separate website.

---

## 0. How this fits the existing app

Memories mirrors the **Wishlist** feature almost one-to-one — the closest
existing analog — so it stays consistent and low-risk:

| Need | Reuse from | 
|------|-----------|
| Multiple photos/videos as files | `WishMedia{fileName,isVideo}` → `wishlist_media/`; picker in `wish_editor`, thumbnails in `wish_media_widgets` |
| Model → JSON string in Hive | `WishItem.encode/decode`, `HiveService.box(...)` |
| Controller + binding + list/detail/editor screens | `wishlist_controller` + `wishlist_binding` + 3 screens |
| Categories (defaults + custom) | `CategoryService` pattern |
| GPS + place name | `LocationService.refresh()` + weather's bigdatacloud reverse-geocode (free, no key) |
| Voice note | `VoiceNoteService` + `VoiceNotesField` (just built) |
| Share/export | `share_plus` |
| Tab plumbing | `AppTab` enum + `NavConfig` + `ShellScreen` |

No new technology stack. Design system (ink + soft accents, scenery cards,
serif headings) carried over.

---

## 1. Information architecture & navigation

- New `AppTab.memories` (icon: `photo_library` / `auto_stories`), added to
  `NavConfig.defaults`. Bottom bar `maxTabs` raised **6 → 7** so it fits
  alongside the current defaults; users can still hide/reorder it in Settings
  like any tab.
- Controller `MemoriesController` registered in `ShellScreen._ensureControllers`
  (permanent), same as Tasks/Wishlist.

**Memories tab → home screen** with three explore modes toggled by a segmented
control: **Feed** (default), **Calendar**, **Map**.

```
┌─ Memories ───────────────── [search] [+] ┐
│  On This Day  (only if matches exist)     │  ← horizontal cards
│  ─────────────────────────────            │
│  [ Feed · Calendar · Map ]  segmented     │
│                                           │
│  Categories  (chips: Food Travel …)       │
│  Favorites   (if any)                     │
│  Recent memories  (photo-centric cards)   │
└───────────────────────────────  (FAB +) ──┘
```

Tapping a category chip → filtered list. Search → full-text over
title/description/category/tags/place.

## 2. Memory creation & editing flow

A **quick-capture bottom sheet** (fast path) and a **full editor** (same sheet,
scrolled). Only **Title** is effectively needed; everything else optional so a
memory saves in seconds.

Fields, in order: cover/photos & video picker (top, photo-centric) · Title ·
Date & time (prefilled now, editable) · Category (chips + "＋ New") · Location
(None → "Use current" / "Search") · Description · Tags (chips) · Rating
(optional 0–5 stars) · Voice note (`VoiceNotesField`) · Favorite toggle.

- **Media**: `image_picker` — pick multiple photos (gallery), take photo
  (camera), pick video. Copied into `memories_media/` (private app dir);
  filenames stored on the model. Reuse the wishlist thumbnail/gallery widgets.
- **Edit/Delete**: from Detail. Deleting a memory removes its media files and
  voice note (an orphan-sweep on startup as a safety net, like voice notes).

## 3. Screens & layouts

1. **MemoriesScreen** — home (sections above; Feed/Calendar/Map toggle).
2. **MemoryEditor** — quick-capture / full editor sheet.
3. **MemoryDetail** — photo-centric: swipeable media carousel, title, date,
   category, place chip (→ "Open in Maps" via `url_launcher` geo: URI),
   description, tags, rating, voice playback, favorite, Edit / Delete / Share.
4. **Category / tag / search results** — a reusable filtered grid/list.
5. **Calendar view** — month grid; dots on days with memories; tap a day → that
   day's memories. (Built in-house with `intl`; no new package.)
6. **Map view** — _Phase 2_ (see §7).
7. **Album detail** — _Phase 2_.

Card style: rounded photo tile with a gradient scrim, title + date + category
chip over the image (matches the new photo-centric, editorial look).

## 4. Data model & database

New Hive box `memories` (+ `memory_albums` for Phase 2), opened in
`HiveService.init()`. Models encode to a JSON string, exactly like `WishItem`.

```
MemoryMedia { fileName: String, isVideo: bool }          // == WishMedia

MemoryItem {
  id (uuid), title,
  momentMs        // the memory's date/time (editable)
  createdAtMs     // when it was added
  category        // normalized key
  media: List<MemoryMedia>
  lat?, lon?, place        // optional location
  description
  tags: List<String>
  rating?         // 0–5, optional
  voicePath?      // file in memories_voice/ (or reuse voice_notes/)
  favorite: bool
  albumId?        // Phase 2
}
```

- **MemoryCategoryService** (mirrors `CategoryService`): defaults = Food,
  Travel, Events, Social, Shopping, Education, Daily Life, Entertainment,
  Others. Custom categories = name **+ icon chosen from a curated icon set**
  (store an icon key, not an arbitrary codepoint, so it's stable and safe).
- Queries the controller exposes: recent (by momentMs desc), byCategory, byTag,
  favorites, search, **onThisDay** (same month/day, earlier years), byDay (for
  calendar), withLocation (for map).

## 5. Media storage & upload strategy

- Photos/videos copied into `…/memories_media/` in the app documents dir
  (private, same as `wishlist_media/`); only filenames persisted, resolved on
  demand (survives app updates). Voice notes under `memories_voice/`.
- Display: photos via `Image.file`; videos show a poster + play overlay and play
  via `video_player` on the detail carousel (reuse `wish_media_widgets`).
- **Export**: `share_plus` shares a memory's text summary + its media files.
- No cloud, no new media packages for MVP.

## 6. Location capture & map

Phased to avoid unnecessary complexity:

- **Phase 1 (no new dependency):**
  - "Use current location" → `LocationService.refresh()` for GPS, then
    reverse-geocode to a readable place (promote weather's bigdatacloud helper
    to a shared `LocationService.describe(lat,lon)`; free, no key).
  - "Search a place" → text search via OpenStreetMap **Nominatim** (free, no
    key) returning candidates to pick; store lat/lon + label.
  - Show location as a chip; "Open in Maps" opens the device map app
    (`geo:`/`https://maps` URI via `url_launcher`).
- **Phase 2 (adds `flutter_map` + OSM tiles, still no API key):** in-app **Map
  view** plotting all located memories as pins; tap a pin → memory. Pick a point
  on the map for manual location.

## 7. Implementation phases & dependencies

**Phase 1 — Core scrapbook (no new packages):**
model + Hive box + `MemoryCategoryService` + controller + binding + nav tab;
quick-capture & full editor (photos/video/voice/tags/rating/date/category +
location capture/search); Memories home (On This Day, Categories, Favorites,
Recent, Search); Detail (carousel, playback, favorite, share/export); Feed +
Calendar views; orphan-media sweep.

**Phase 2 — Depth (adds `flutter_map`):**
in-app Map view with pins; Albums/Collections; Monthly & Yearly recaps.

Dependencies already present cover Phase 1 entirely (`image_picker`,
`video_player`, `geolocator`, `permission_handler`, `uuid`, `share_plus`,
`url_launcher`, `path_provider`, `record`/`audioplayers`). Phase 2 adds
`flutter_map` only.

---

## Decisions (confirmed)

1. **Map:** Phase-1 = capture GPS + reverse-geocode + place search + "open in
   Maps" link; in-app pin map deferred to Phase 2. ✅
2. **Nav:** Memories is an **optional tab, OFF by default** (like Weather) —
   the user enables it in Settings; `maxTabs` stays 6. ✅
3. **Custom category icons:** chosen from a curated icon set (not free-form). ✅
4. **Scope of first build:** all of **Phase 1** in one go. ✅
