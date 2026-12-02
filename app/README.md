# Maida SACCO App

Flutter mobile app for Maida SACCO (Android first, iOS-ready).

## Setup
```bash
fvm install stable
fvm use stable
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
cp env/example.json env/dev.json
# edit env/dev.json with local Supabase values
```

## Run
```bash
fvm flutter run --dart-define-from-file=env/dev.json
```

## Test
```bash
fvm flutter analyze
fvm dart format --output=none --set-exit-if-changed .
fvm flutter test --coverage
fvm flutter test integration_test
```

## Env
Required dart defines via `--dart-define-from-file`:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SENTRY_DSN` (optional)
- `APP_ENV` (`dev|staging|prod`)

## Release
Tag `v*` triggers `.github/workflows/app-release.yml`. Provide signing secrets in GitHub Actions; never commit keystores.

## Notes
- Fonts `Caladea` and `Carlito` must be bundled under `assets/fonts/` before release (SIL Open Font License). Placeholder files are not included in this scaffold; add licensed font files before production build.
- `flutter_launcher_icons` and `flutter_native_splash` are configured in `pubspec.yaml`.
