# PocketFlow — Expense Tracker

**A beautiful, offline-first personal finance app for Android.**
Track expenses, plan budgets, reach savings goals — with zero accounts, zero cloud, zero data collection.

<p>
  <img src="assets/icon/icon.png" alt="PocketFlow icon" width="96">
</p>

## Features

- **Transactions** — quick add/edit for income & expenses with categories, payment methods, notes, search, filters, sorting and swipe actions
- **Budgets** — daily / weekly / monthly, overall or per category, with animated progress rings and near-limit alerts
- **Savings goals** — targets, deadlines, progress tracking and completion celebrations
- **Reports** — interactive pie, bar and line charts; daily → yearly periods; category analysis; income vs expense
- **Calendar** — month grid with per-day totals and transaction lists
- **Insights** — daily spending insight, tracking streaks, monthly overview
- **Export & backup** — PDF reports, CSV export, one-tap JSON backup/restore — all offline
- **Reminders** — local daily expense reminder, monthly budget review and bill reminders
- **Design** — Material 3 with dynamic Material You colors, Inter typography, OLED-friendly dark mode
- **Privacy** — 100% offline; the app collects no personal data (ads are served by Google AdMob)

## Architecture

Clean architecture with Riverpod state management:

```
lib/
├── core/           # constants, theme, utilities (analytics, formatting)
├── models/         # Hive entities with hand-written TypeAdapters
├── repositories/   # thin CRUD layer over Hive boxes
├── services/       # Hive init, ads, notifications, export, backup
├── providers/      # Riverpod state & derived view-models
├── routes/         # go_router configuration (StatefulShellRoute)
├── screens/        # feature screens (dashboard, budget, reports, ...)
└── widgets/        # shared UI (charts, tiles, empty states, ads)
```

**Stack:** Flutter 3 · Riverpod · go_router · Hive · fl_chart · google_mobile_ads · flutter_local_notifications · pdf/printing · dynamic_color

## Getting started

```bash
flutter pub get
flutter run
```

### Release build

1. Place your keystore at `android/app/pocketflow-release-key.p12`
2. Create `android/key.properties`:
   ```properties
   storePassword=***
   keyPassword=***
   keyAlias=***
   storeFile=pocketflow-release-key.p12
   ```
3. Build:
   ```bash
   flutter build appbundle --release
   ```

R8 minification and resource shrinking are enabled; rules live in
`android/app/proguard-rules.pro`.

> The keystore and `key.properties` are **git-ignored** — never commit signing
> credentials.

### Ads

The repo ships with **Google's public test ad units**. Before releasing, set your real
AdMob IDs in `lib/core/constants/app_constants.dart` and the
`APPLICATION_ID` in `android/app/src/main/AndroidManifest.xml`.

### Regenerating the launcher icon

```bash
flutter test tool/generate_icons_test.dart   # draws assets/icon/*.png
dart run flutter_launcher_icons              # generates all mipmap densities
```

## Legal

- [Privacy Policy](docs/privacy-policy.html) · [Terms of Service](docs/terms.html)
  (publish via GitHub Pages: Settings → Pages → deploy from `docs/`)

## Store listing

Play Store copy, keywords, data-safety answers and release notes live in
[`store/listing.md`](store/listing.md); marketing assets in `store/`.

## Tests

```bash
flutter analyze
flutter test
```

---

© 2026 Benimad. All rights reserved.
