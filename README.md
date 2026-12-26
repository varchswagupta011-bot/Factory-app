# Visor Factory Suite — 3 Mobile Apps (Flutter + Firebase)

Includes all **3 standalone mobile apps** from one shared Flutter codebase, backed by a **free 24/7 Firebase Firestore (`factory-app-93cf7`)** database — no laptop or server needs to stay on.

- **Owner App** (`lib/main_owner.dart`) — Google OAuth restricted to `swatantra.gupta001@gmail.com`, local-photo visor catalog, 3-tap per-customer custom rates, ERPNext-style **Sales Invoice / Image Bill Maker** (PNG rendered on phone, auto-creates linked order, previous balance OFF by default), orders & dispatch, salaried staff management (`Cutting` / `Assembly` / `Both`), and unified **`+` / `−` General Ledgers**.
- **Labor App** (`lib/main_labor.dart`) — Name + Password login, daily `Cutting` / `Assembly` production logs limited to predefined work scope, salary-based ledger (read-only). Zero access to customer orders, rates, or bills.
- **Customer App** (`lib/main_customer.dart`) — Google OAuth login with one-time Name & Phone onboarding, clean `Visor Catalog`, order tracking, pre-dispatch change requests, ERPNext-style bills, and read-only own ledger.

## Internet-Only & Auto-Update (Zero Manual Re-sharing)
- **Internet-Only Mode:** Firestore offline persistence is disabled and `InternetAndUpdateGate` verifies live HTTPS connectivity on startup, every app resume, and every 20 seconds. If offline, the app displays a blocking **Internet Connection Required** screen until connectivity returns.
- **Automatic In-App Updates:** Every time you push to `main`:
  1. GitHub Actions ([.github/workflows/build-and-release.yml](.github/workflows/build-and-release.yml)) runs `flutter test`, auto-increments the build number (`github.run_number`), signs all 3 release APKs with the **same persistent keystore** from encrypted GitHub Secret `ANDROID_DEBUG_KEYSTORE_BASE64`, and publishes a **GitHub Release** with `visor-owner.apk`, `visor-labor.apk`, `visor-customer.apk`, and `version.json`.
  2. Installed phones check `version.json` on **every launch & resume**. When a newer build is found, they block usage with **Update Available**, download the matching APK with a live progress bar, and launch Android's in-place installer (one tap on **Install** — logins & data stay intact).

## First-Time Android Download Links (Always Latest)
- **Owner APK:** `https://github.com/varchswagupta011-bot/Factory-app/releases/latest/download/visor-owner.apk`
- **Labor APK:** `https://github.com/varchswagupta011-bot/Factory-app/releases/latest/download/visor-labor.apk`
- **Customer APK:** `https://github.com/varchswagupta011-bot/Factory-app/releases/latest/download/visor-customer.apk`

## Local Verification
```powershell
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```

## Firebase Status (`factory-app-93cf7`)
See [NEXT_STEPS_FIREBASE.md](NEXT_STEPS_FIREBASE.md) for the Android SHA-1 / SHA-256 fingerprints required for Google Sign-In.
