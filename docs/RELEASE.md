# Release Guide

Release builds and store uploads are driven by GitHub Actions.

## Version Tags

Releases are triggered by version tags that match:

```text
v*.*.*
```

Create and push a release tag from `main`:

```bash
git checkout main
git pull origin main
git tag v1.2.0
git push origin v1.2.0
```

Use semantic versioning:

```text
v<MAJOR>.<MINOR>.<PATCH>
```

Examples:

```text
v1.0.0  first public release
v1.1.0  new backwards-compatible feature
v1.1.1  bug fix or small tweak
v2.0.0  breaking change or major milestone
```

Unlike a manual setup, do not edit version files by hand. The workflows derive:

- Version name from the tag, for example `v1.2.0` becomes `1.2.0`.
- Build number from the GitHub Actions run number.

## Android: Google Play

[![Build (& Deploy to Google Play) Android APP](https://github.com/KimiYang951116/JioLeh/actions/workflows/android-ci.yml/badge.svg)](https://github.com/KimiYang951116/JioLeh/actions/workflows/android-ci.yml)

Pushing a `v*.*.*` tag triggers `.github/workflows/android-ci.yml`.

The workflow:

- Builds a signed Android App Bundle (AAB).
- Builds a signed Android Package (APK).
- Uploads the Android App Bundle to the Google Play internal track.
- Attaches build files to the GitHub Release.

## iOS: TestFlight

[![Build (& Deploy to TestFlight) iOS APP](https://github.com/KimiYang951116/JioLeh/actions/workflows/ios-ci.yml/badge.svg)](https://github.com/KimiYang951116/JioLeh/actions/workflows/ios-ci.yml)

Pushing a `v*.*.*` tag also triggers `.github/workflows/ios-ci.yml`.

The workflow:

- Builds a signed iOS App Store Package (IPA).
- Uploads the IPA to TestFlight.
- Attaches the IPA to the GitHub Release.

## Required Secrets

Release workflows depend on GitHub Actions secrets for:

- Mapbox.
- Supabase.
- Android signing.
- Google Play.
- Apple signing.
- App Store Connect.

Do not hard-code these values in the repository.

## App Review Compliance

The App Store rejects apps with user-generated content that cannot moderate it,
and apps that create accounts but cannot delete them. What satisfies those rules
lives in the app, so keep it working when touching these areas:

| Guideline | What the app does | Where |
|---|---|---|
| 1.2 — filter objectionable content | Offensive-language screening on reviews, place names, OpenJio captions, chat messages, display names, and bios | `lib/util/content_filter.dart` |
| 1.2 — report mechanism | ••• menu on reviews, chat messages, and profiles, into `content_reports`; three reports auto-hide a pin | `lib/widgets/report_content_sheet.dart`, `supabase/migrations/20260809100000_content_moderation.sql` |
| 1.2 — block abusive users | Block from a profile, a review, or a chat message; unblock in Settings | `lib/pages/profile/blocked_accounts_page.dart` |
| 1.2 — published contact info and terms | Community guidelines with the support address, linked from sign-in and Settings | `lib/pages/profile/community_guidelines_page.dart`, `lib/config/support_contact.dart` |
| 5.1.1(v) — account deletion | Settings → Delete account, typed confirmation, one server transaction | `lib/pages/profile/settings_page.dart`, `supabase/migrations/20260809110000_delete_own_account.sql` |

Before submitting, check that `SupportContact.email` is an inbox somebody reads
and matches the support contact on the App Store listing, and that reports get
looked at within the 24 hours the app promises.

## Pre-Release Checklist

Before tagging a release:

- Merge the release-ready changes into `main`.
- Confirm pull request checks are green.
- Run build validation for changes that affect native code, dependencies,
  release configuration, or environment setup.
- Confirm required release secrets are configured.
- Confirm user-facing changes are reflected in release notes or the GitHub
  Release description.
