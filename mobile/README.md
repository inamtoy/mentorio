# Mentorio mobile

Flutter app for **students and teachers** (Android + iOS). Admins, parents and
super-admins who sign in are sent to mentorio.uz.

Stack: Flutter (stable ≥ 3.47), Riverpod, go_router, dio, flutter_secure_storage.
Code lives in `lib/core` (api, auth, theme, glass, widgets) and
`lib/features/<module>/{data,domain,presentation}`.

## API

The app talks to the backend's mobile endpoints (`/api/v1/auth/mobile/login/`,
`/api/v1/auth/mobile/refresh/`, see `backend/README.md` → "Mobile app API").
Tokens are kept only in secure storage; a 401 triggers one refresh, then the
user is sent back to the login screen.

The base URL comes from `--dart-define=API_URL=...` and defaults to
`https://mentorio.uz/api/`.

## Running locally

Never test against production. Start the local backend, then:

```sh
# Android emulator or a USB device: forward the device's port 8000 to the PC
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_URL=http://127.0.0.1:8000/api/
```

Debug builds allow cleartext HTTP only to `127.0.0.1` / `localhost`
(`android/app/src/debug/res/xml/network_security_config.xml`); release builds
are HTTPS-only.

## Checks

```sh
flutter analyze
flutter test
dart format lib test   # 120 columns, set in analysis_options.yaml
```

After editing `lib/l10n/*.arb` run `flutter gen-l10n`. All user-facing text
lives in the ARB files (Uzbek Latin is the template, Russian second).

## Icons and splash

Generated from `assets/icon/` by:

```sh
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The logo files in `assets/brand/` are crops of `logo/` at the repo root: do not
recolour, redraw or change their proportions.

## Windows notes

- If the project and the pub cache are on different drives, Kotlin's
  incremental cache fails ("Could not close incremental caches");
  `android/gradle.properties` sets `kotlin.incremental=false` for this.
- The Android build needs NDK 28.2.13676358 (install it with `sdkmanager`
  using `--package_file`, because `cmd` splits `ndk;28.2...` at the `;`).

## Tests

- `test/core`, `test/features`: API client, session, offline cache, domain rules.
- `test/screens`: the whole app over a fake API (`test/support`). `layout_test`
  opens every screen in uz/ru on a small phone, with large text and in
  landscape, and fails on any overflow: add new routes to its lists.
  `flows_test` covers sign-in, submitting homework, roll call and sign-out.

CI runs the checks above on every pull request to `main`.

## Release

The release key identifies the app for good: if it is lost, installed apps can
no longer be updated. Create it once, keep it outside the repo, and back up the
file and its passwords in two safe places:

```sh
keytool -genkeypair -v -keystore mentorio-release.jks -alias mentorio \
  -keyalg RSA -keysize 4096 -validity 10000
```

(`keytool` comes with Android Studio, in `jbr/bin`.) Then create
`android/key.properties`:

```properties
storeFile=C:/path/outside/the/repo/mentorio-release.jks
storePassword=...
keyAlias=mentorio
keyPassword=...
```

Keystores and `key.properties` are git-ignored. Never commit them.

Raise `version` in `pubspec.yaml` (the number after `+` must grow every time):

```sh
flutter build apk --release --split-per-abi   # direct install
flutter build appbundle --release             # Google Play
```

Without `key.properties` a release build stops with an error. To try release
mode locally, set `MENTORIO_DEBUG_SIGNING=1`; never give that APK to users.

The app needs the backend's mobile endpoints on the server it points to, so
deploy the backend first.
