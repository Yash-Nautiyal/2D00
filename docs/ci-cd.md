# CI/CD

GitHub Actions runs the checks. fastlane uploads Android builds to Google Play.
iOS / TestFlight is not set up yet (see [Later: iOS](#later-ios)).

## Files

| File | What it does |
|------|--------------|
| `.github/workflows/ci.yml` | Checks every pull request and every push to `main`. |
| `.github/workflows/release.yml` | Builds a signed AAB and uploads it to the Play **internal** track. |
| `android/fastlane/Fastfile` | The lanes `internal` and `promote`. |
| `android/fastlane/Appfile` | The package name `tech.app2doo` and the Play key path. |
| `android/Gemfile`, `android/Gemfile.lock` | Pin fastlane. |

## CI (`ci.yml`)

It runs on `ubuntu-latest` with Flutter 3.41.2 and Java 17. It caches the Flutter SDK, the pub cache and Gradle. The steps:

1. `flutter pub get`
2. `dart format --output=none --set-exit-if-changed lib test`. Run `dart format lib test` before you push, or this step fails.
3. `flutter analyze --no-fatal-infos`. Infos (such as `withOpacity` deprecations) are shown but do not fail the build. Warnings and errors fail it.
4. `flutter test`
5. `flutter build apk --debug`. This only proves that the app compiles.

CI uses no secrets, so pull requests from forks also work. The debug build has empty Supabase values. That is fine, because the build is never run.

Pushes to branches other than `main` run CI only when a pull request is open for them. This avoids running everything twice.

## Release (`release.yml`)

There are two ways to start a release:

- **Push a tag** that starts with `v`. This runs the `internal` lane:
  ```bash
  git tag v1.0.0 && git push origin v1.0.0
  ```
- **Run it by hand:** go to GitHub → Actions → Release → Run workflow. Choose a lane:
  - `internal` builds and uploads to the internal track.
  - `promote` moves the latest internal release to production.

### Version numbers

- The **version name** (for example `1.0.0`) comes from `version:` in `pubspec.yaml`. Change it there when you want a new name.
- The **build number** (Play `versionCode`) is `GITHUB_RUN_NUMBER + 100` on CI. It goes up on every release run, so you never edit it by hand. The offset 100 keeps it above the codes Play already has (pubspec is at `+4`). If Play ever rejects a code as "already used", raise `BUILD_NUMBER_OFFSET` in the Fastfile.
- A local `fastlane internal` run has no run number, so it uses the `+N` from `pubspec.yaml`.

### Lanes

Run the lanes from `android/`:

```bash
cd android && bundle install
```

```bash
bundle exec fastlane lanes
```

- `internal`: runs `flutter build appbundle --release --dart-define-from-file=config.json`, then uploads the AAB to the internal track. Store listing, screenshots and changelogs are not touched; you edit those in the Play Console.
- `promote`: promotes the latest internal release. The default target is production, with a 100% rollout. To promote to another track, pass `to:`:
  ```bash
  bundle exec fastlane promote to:beta
  ```

A local run needs the same files that CI writes:

- `config.json` in the repo root
- `android/key.properties` with your upload keystore
- `PLAY_JSON_KEY_PATH=/path/to/play-key.json` in your environment

## Secrets

Add these under GitHub → repo **Settings → Secrets and variables → Actions → New repository secret**. Only `release.yml` uses them. Never commit any of these values.

| Secret | What goes in it |
|--------|-----------------|
| `SUPABASE_URL` | Your project URL, such as `https://<ref>.supabase.co`. This is the same value as in `config.json`. |
| `SUPABASE_ANON_KEY` | The anon (public) key from `config.json`. |
| `ANDROID_KEYSTORE_BASE64` | Your upload keystore (`.jks`), encoded as base64. |
| `ANDROID_KEYSTORE_PASSWORD` | The keystore password. This is `storePassword` in `android/key.properties`. |
| `ANDROID_KEY_ALIAS` | The key alias. This is `keyAlias` in `android/key.properties`. |
| `ANDROID_KEY_PASSWORD` | The key password. This is `keyPassword` in `android/key.properties`. |
| `PLAY_SERVICE_ACCOUNT_JSON` | The full JSON key of a Google Cloud service account that has access to the app in Play Console. |

### How to create each secret

**Supabase.** Copy the two values from your local `config.json`. You can also find them in the Supabase dashboard → Project Settings → API.

**Upload keystore.** Use the keystore that your local `android/key.properties` points to (`storeFile`). It must be the same upload key that Play already knows, or Play rejects the upload. Encode it without line breaks and copy it to the clipboard:

```bash
base64 -i /path/to/upload-keystore.jks | pbcopy
```

Paste the clipboard into `ANDROID_KEYSTORE_BASE64`. Copy the three other values from `android/key.properties`.

If you lost the upload key, ask Play Console for a reset: Test and release → Setup → App signing → Request upload key reset.

**Play service account.**

1. In Google Cloud Console, pick or create a project.
2. Enable the **Google Play Android Developer API** for that project.
3. Go to IAM & Admin → Service accounts → Create service account. It needs no Cloud roles.
4. On the new account, open Keys → Add key → JSON. A `.json` file downloads.
5. In Play Console, go to Users and permissions → Invite new users. Enter the service account's email address.
6. Give the account access to the 2DOO app with these permissions:
   - Release apps to testing tracks
   - Release to production
   - Manage testing tracks
7. Paste the whole content of the `.json` file into `PLAY_SERVICE_ACCOUNT_JSON`. Then delete the downloaded file, or keep it somewhere safe outside the repo.

You can check the key locally before you add it:

```bash
cd android && bundle exec fastlane run validate_play_store_json_key json_key:/path/to/key.json
```

### Not secrets

`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` and `lib/firebase_options.dart` are already committed. Firebase client config is meant to ship inside the app, so CI does not need these files as secrets.

Note: the line `.kotlin/android/app/google-services.json` in the root `.gitignore` is two lines that got joined. It ignores neither `.kotlin/` nor the file. This changes nothing today, because the file is tracked.

## How CI handles signing

`android/app/build.gradle.kts` uses the release signing config only when `android/key.properties` exists. Otherwise it falls back to the debug keys. CI's debug build has no `key.properties`, and a local `flutter run --release` works without one. The release workflow writes `key.properties`, so uploads are always signed with the upload key.

## Later: iOS

Nothing for iOS is set up yet. To add TestFlight:

1. Create `ios/fastlane/` with a `beta` lane. The lane runs `flutter build ipa` and then `upload_to_testflight`.
2. Choose a signing method:
   - an App Store Connect API key (`.p8`, key ID, issuer ID) with automatic signing, or
   - `match` with a private certificates repo.
3. Add a `macos-latest` job to `release.yml`.
