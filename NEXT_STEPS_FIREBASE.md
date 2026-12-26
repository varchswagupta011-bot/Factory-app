# Live Firebase Setup Status (`factory-app-93cf7`)

All 3 Flutter apps (**Owner**, **Labor**, **Customer**) are now **wired directly to live Firebase Auth + Cloud Firestore** on the free Spark Plan (no credit card, 24/7 cloud sync, zero laptop needed).

## Completed Automatically
- [x] Firebase CLI (`16.0.1`) logged in as **`varchswagupta011@gmail.com`**
- [x] FlutterFire CLI (`1.5.0`) ran `flutterfire configure --project=factory-app-93cf7 --platforms=android,ios,web`
  - Generated `lib/firebase_options.dart`
  - Added `android/app/google-services.json` and `com.google.gms.google-services` Gradle plugin
  - Registered Web (`1:403678077703:web:505e6737c7bd22bbe41ba2`), Android (`1:403678077703:android:4496825d85d58fcbe41ba2`), and iOS (`1:403678077703:ios:c34ac340a64739d0e41ba2`)
- [x] Verified Firestore `(default)` database (`STANDARD`, `FIRESTORE_NATIVE`)
- [x] Deployed `firestore.rules` (compiled & released) and `firestore.indexes.json`
- [x] Added `google_sign_in: ^6.2.2` and wired live Google OAuth + Labor Name/Password Firebase Auth + role-scoped real-time `snapshots()` streams across all 3 apps

## One Manual Step Required for Android Google Sign-In
In **Firebase Console → Project Settings → Your apps → Android app (`com.visorfactory.visor_factory_app`) → Add fingerprint**, paste these two debug signing fingerprints (used by the built APKs):

- **SHA-1:** `4C:DC:AA:DB:60:B8:42:05:4F:CF:E8:E9:16:28:A0:02:47:66:B2:5B`
- **SHA-256:** `5C:13:42:07:B8:0B:27:4F:63:BF:F6:CA:BA:C7:86:B0:03:64:31:2C:2A:84:17:CC:F3:70:43:80:F2:4C:6C:E4`

> If Google Sign-In ever says `ApiException: 10` on Android, re-download `google-services.json` after adding SHA-1/SHA-256 and rebuild.

## Also Check in Firebase Console (Authentication)
- **Authentication → Sign-in method → Google:** Enabled (select `varchswagupta011@gmail.com` as support email).
- **Authentication → Sign-in method → Email/Password:** Enabled (used automatically behind the scenes for Labor **Name + Password** logins via `<worker_slug>@labor.visorfactory.internal`, keeping zero raw passwords in Firestore).
- **Authentication → Settings → Authorized domains:** `localhost` is allowed automatically for web testing (`http://localhost:8090`).

## How Login Works Live
- **Owner App (`visor-owner.apk`):** Google OAuth strictly restricted to **`swatantra.gupta001@gmail.com`**. Auto-creates `users/{uid}` on first sign-in.
- **Labor App (`visor-labor.apk`):** **Name + Password**. Owner adds workers inside the Owner App using a secondary `FirebaseApp` so the Owner stays signed in!
- **Customer App (`visor-customer.apk`):** Google OAuth. Returning buyers go straight in; new buyers enter **Full Name / Shop Name** and **Mobile Number** once.
- **One-Time Login:** Firebase Auth persists sessions automatically on Android, iOS, and Web until the user taps **Sign out**.

## Standalone Release APKs (`build/apks/`)
- `visor-owner.apk` (`lib/main_owner.dart`)
- `visor-labor.apk` (`lib/main_labor.dart`)
- `visor-customer.apk` (`lib/main_customer.dart`)

> **Note on Owner changing a worker's password later:** Firebase client SDKs cannot change another user's password directly (requires Admin SDK / Blaze Cloud Function). Set the worker's password when adding them in the Owner App.
