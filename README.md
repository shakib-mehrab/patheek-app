# পথিক — Pathik (Android app)

The native Flutter version of [Pathik](https://pathik-db6ee.web.app), a Bangla-first guide to getting around Bangladesh.
It works offline, uses the same datasets as the web app, and **updates itself from GitHub Releases**.

## What's inside

| Area | What you get | Data |
|---|---|---|
| **Dhaka local bus** (new) | From → to route finder: direct buses, journeys with one change, walking between nearby stops, estimated BRTA fare, stop list with fares from your stop, route map, "stops near me" | Pathik bus list (183 buses, 250 stops), stop locations from OpenStreetMap Nominatim, BRTA rate ৳2.70/km (min ৳10) |
| Metro (MRT-6) | Fare calculator, next trains, trains on the line now, station gates and what's nearby | DTCA / DMTCL, OpenStreetMap |
| Intercity trains | 120 trains, off-day warnings, running now, booking link | Bangladesh Railway timetable |
| Explore | 64 districts, 576 places, GI products | Wikidata, Wikipedia, Commons |
| Food, stays, markets, bus terminals | Search, district filter, near me, open now | OpenStreetMap |
| **Community** (shared with the website) | Google / email login, "still correct?" votes, report a mistake, likes and reviews on food/stays/markets, points, leaderboard, my contributions, moderator corrections shown live | Pathik's Firebase project `pathik-db6ee` |
| **Trip planner** | Trips with budget, members, expenses and who-pays-whom, places, to-do list, share link, turn into a travel guide | same `tours` documents as the website |
| Map, saved, search, Bangla/English, light/dark theme | | |

The admin and moderator panel stays on the website.

## How it's built

```
lib/
  main.dart              app start, Firebase, language/theme, update check
  firebase_options.dart  Pathik's Firebase project (public client IDs, not secrets)
  community/             auth, trust layer (votes/reports), likes & reviews
  app/router.dart        go_router: 5 tabs + detail pages
  core/                  i18n (tx('বাংলা','English')), formatting, theme (same tokens as the web)
  data/                  models, repository (bundled JSON → refreshed daily from the website),
                         metro schedule, bus_router.dart (route finder), saved items,
                         overlay.dart (moderator corrections from Firestore, like the website)
  features/              one file per screen
  update/updater.dart    GitHub Releases → download APK → Android installer
assets/data/             datasets (copied from the web app's public/data + dhakaBus.json)
tool/                    data builders for the bus dataset (Node, no dependencies)
```

Data freshness: the app ships with the datasets inside, and once a day it downloads newer copies from
`https://pathik-db6ee.web.app/data/<name>.json`. Fixing data on the website fixes the app without a new release.

## Firebase (same database as the website)

The Android app is registered in the Firebase project `pathik-db6ee` as **Pathik Android**
(`com.shakibmehrab.patheek`) with the release key's SHA-1 and SHA-256, so Google sign-in works in
release builds. Debug builds use a different key, so Google sign-in only works in release APKs
(email login works everywhere). The app writes the same documents as the website and relies on the
website's `firestore.rules`; there is nothing app-specific on the server.

New signing key? Add its fingerprints:
`firebase apps:android:sha:create 1:818804528246:android:2824eabd6bf72fb152fb57 <SHA1>`

Map tiles come from OpenStreetMap's free servers. For many users, build with
`--dart-define=TILE_URL=https://…/{z}/{x}/{y}.png` from a tile provider.

## Develop

Needs Flutter (installed at `D:\dev\flutter`, pub cache `D:\.pub-cache`).

```powershell
flutter pub get
flutter run -d chrome        # quick preview in Chrome
flutter test
flutter analyze
```

### Rebuild the bus data

```powershell
node tool/geocode_stops.mjs      # stop locations from Nominatim (cached in data-raw/geocache.json)
node tool/geocode_aliases.mjs    # second pass with other spellings
node tool/build_bus_data.mjs     # → assets/data/dhakaBus.json
```

Wrong stop location? Add a pin in `tool/stop_pins.mjs` and rebuild.

## Release (and in-app update)

1. Bump nothing by hand: the tag decides the version.
2. Tag and push: `git tag -a v1.0.1+2 -m "What changed"` then `git push origin v1.0.1+2`.
   The number after `+` is the Android version code and must always go up.
3. GitHub Actions builds signed APKs, one per CPU type (`pathik-arm64-v8a.apk`, `pathik-armeabi-v7a.apk`,
   `pathik-x86_64.apk`), and publishes the release. The updater picks the one that fits the phone.
4. Installed apps see it on next launch (or **Me → Check for updates**) and install it in one tap.

Signing key: `D:\_secrets\patheek-app` (never commit it). The same key is stored as repo secrets
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
Losing the key means users have to uninstall before they can update.

## Data licences

OpenStreetMap data © OpenStreetMap contributors, ODbL 1.0. Wikipedia text CC BY-SA 4.0, Wikidata CC0.
Photo licences are on each Commons file page. Bus fares are estimates from the BRTA per-km rate.
