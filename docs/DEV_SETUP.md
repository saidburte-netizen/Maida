# Development Setup

## Tool versions (detected in this environment)
- Git: `git 2.43.0`
- Node: `v22.23.2`
- GitHub CLI: not installed in this environment
- FVM/Flutter: not installed in this environment
- Android SDK cmdline-tools/platform-tools: not installed in this environment
- JDK 17: not installed in this environment
- Docker: not installed in this environment
- Supabase CLI: not installed in this environment
- Deno: not installed in this environment

> The CI workflows install required toolchains. Local developers should install the tools below.

## Required tools
1. Git
2. GitHub CLI (`gh auth login`)
3. FVM + Flutter stable (`fvm install stable`, `fvm use stable`)
4. Android SDK cmdline-tools + platform-tools, Android licenses accepted
5. JDK 17
6. Docker Desktop / Docker Engine
7. Supabase CLI
8. Deno
9. Node 20+
10. sqlfluff (optional locally, used for SQL linting)

## Repo setup
```bash
git clone https://github.com/saidburte-netizen/Maida.git
cd Maida
```

## App setup
```bash
cd app
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
cp env/example.json env/dev.json # fill real local values, do not commit
fvm flutter run --dart-define-from-file=env/dev.json
```

## Backend setup
```bash
supabase start
supabase db reset
supabase test db
supabase db lint
```

## Environment files
- Commit only `app/env/example.json`.
- Real env files (`app/env/dev.json`, staging/prod files) are git-ignored.
- Required keys: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SENTRY_DSN`, `APP_ENV`.

## Supabase local flow
- `supabase start` - start local stack
- `supabase db reset` - apply all migrations + seed
- `supabase test db` - run pgTAP tests
- `supabase db lint` - lint schema
- `supabase db diff` - detect schema drift

## Release
- Android release builds are created by `.github/workflows/app-release.yml` on `v*` tags.
- Keystore secrets: `ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.
- Never commit keystores or key.properties.
