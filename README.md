# পথিক — Pathik (Android app)

The native Flutter version of [Pathik](https://pathik-db6ee.web.app), a Bangla-first guide to getting around Bangladesh.
It works offline, uses the same datasets as the web app, and **updates itself from GitHub Releases**.

## What's inside (v1)

| Area | What you get | Data |
|---|---|---|
| **Dhaka local bus** (new) | From → to route finder: direct buses, journeys with one change, walking between nearby stops, estimated BRTA fare, stop list with fares from your stop, route map, "stops near me" | Pathik bus list (183 buses, 250 stops), stop locations from OpenStreetMap Nominatim, BRTA rate ৳2.70/km (min ৳10) |
| Metro (MRT-6) | Fare calculator, next trains, trains on the line now, station gates and what's nearby | DTCA / DMTCL, OpenStreetMap |
| Intercity trains | 120 trains, off-day warnings, running now, booking link | Bangladesh Railway timetable |
| Explore | 64 districts, 576 places, GI products | Wikidata, Wikipedia, Commons |
| Food, stays, markets, bus terminals | Search, district filter, near me, open now | OpenStreetMap |
| Map, saved, search, Bangla/English | | |

Not in the app yet (use the website): login, reviews, votes, reports, trip planner, admin.

## How it's built

```
lib/
  main.dart              app start, language, update check
  app/router.dart        go_router: 5 tabs + detail pages
  core/                  i18n (tx('বাংলা','English')), formatting, theme (same tokens as the web)
  data/                  models, repository (bundled JSON → refreshed daily from the website),
                         metro schedule, bus_router.dart (route finder), saved items
  features/              one file per screen
  update/updater.dart    GitHub Releases → download APK → Android installer
assets/data/             datasets (copied from the web app's public/data + dhakaBus.json)
tool/                    data builders for the bus dataset (Node, no dependencies)
```

Data freshness: the app ships with the datasets inside, and once a day it downloads newer copies from
`https://pathik-db6ee.web.app/data/<name>.json`. Fixing data on the website fixes the app without a new release.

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
3. GitHub Actions builds a signed APK and publishes the release with `pathik.apk`.
4. Installed apps see it on next launch (or **Me → Check for updates**) and install it in one tap.

Signing key: `D:\_secrets\patheek-app` (never commit it). The same key is stored as repo secrets
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
Losing the key means users have to uninstall before they can update.

## Data licences

OpenStreetMap data © OpenStreetMap contributors, ODbL 1.0. Wikipedia text CC BY-SA 4.0, Wikidata CC0.
Photo licences are on each Commons file page. Bus fares are estimates from the BRTA per-km rate.
