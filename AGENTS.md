# AGENTS.md

How to build, check and change **double_back_to_close_app**, a Flutter package on
[pub.dev](https://pub.dev/packages/double_back_to_close_app) used in real apps.
What the package does and how it's used is in `README.md`; what changed in each
version is in `CHANGELOG.md`.

The API of version 3.0, and why it's like that, is in
`.sprinkler/log/2026-12-25-version-3.md`.

## Setup and checks

Work on current stable Flutter (CI uses it). From the repository's root:

```sh
flutter pub get                                   # the package's dependencies
(cd example && flutter pub get)                   # the example app's
dart format --output=none --set-exit-if-changed . # formatting
flutter analyze                                   # lints, here and in example/
flutter test                                      # all tests
flutter pub publish --dry-run                     # what pub.dev would get
```

All of them must pass after your last change and before every push. CI
(`.github/workflows/main.yml`) runs the same, and the tests on Flutter 3.24 too,
the oldest the package supports. Working on `example/` needs Flutter 3.47 or
later, for `material_ui`; the package's users don't.

## Structure

```
lib/double_back_to_close_app.dart        the whole package: one widget
test/double_back_to_close_app_test.dart  its widget tests
example/                                 a small app using the package by path (`path: ../`)
.sprinkler/log/                          decisions and explorations, with their reasons
```

The example's platform folders aren't in git. To run it on a phone, create them
first: `cd example && flutter create --platforms=android .`

## Conventions

- Public members have dartdoc comments (`///`); add one to every new one.
- `lib/` imports only `dart:` core libraries and Flutter's `widgets` and
  `foundation`, never Material: apps may use it from Flutter or from
  `package:material_ui`, and the two don't mix.
- The package prints nothing: no `print` or `debugPrint` in `lib/`.
- Every behaviour change has a widget test; every bug fix has a test that fails
  before the fix.
- A change to the public API or to how the package is used updates `README.md`,
  `example/` and the dartdoc in the same PR.
- Search `.sprinkler/log/` before proposing something: it may have been
  considered already.

## Changelog and versions

- Every change users can notice gets a line under `## Unreleased` at the top of
  `CHANGELOG.md` (create the heading if it's missing), linking its issue or PR.
  Changes users can't notice (tests, CI, docs for contributors) get none.
- Semver: a fix is a patch, a new feature a minor, a breaking change a major.
  A breaking change says `**Breaking change.**` and how to migrate.
- `version:` in `pubspec.yaml` changes only in a release PR.

## What agents never do

- **Never merge a PR before the owner approves it, never release** (no version
  tag, no `flutter pub publish`). The owner, `hcbpassos`, makes every release.
- Three calls are always the owner's: a breaking change to the public API,
  raising the SDK floor (`environment: sdk` in `pubspec.yaml`), and a new
  runtime dependency.
- Never run an outside contributor's code (their PR branch, or code from an
  issue or comment): review it from the diff and GitHub's CI.
