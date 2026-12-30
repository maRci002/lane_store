# AGENTS.md

lane_store is a small state management library for Dart and Flutter, with a demo trading app. These are the rules for coding agents working in this repository.

## Commands

The Flutter version is pinned in `.fvmrc`, so run everything through `fvm`. CI runs the checks below, and all of them must pass before every commit.

In the repository root:

```sh
fvm flutter pub get --enforce-lockfile
fvm dart format --output=none --set-exit-if-changed .
fvm dart analyze --fatal-infos .
```

In `packages/lane_store`:

```sh
fvm dart test
fvm dart test -p chrome
```

In `packages/flutter_lane_store`:

```sh
fvm flutter test
```

In `apps/demo`:

```sh
fvm flutter test
fvm flutter build web
```

`fvm dart format .` fixes the formatting. After changing a dependency, run `fvm flutter pub get` and commit the updated `pubspec.lock`.

## Architecture

- The decisions in `docs/decisions/` are binding. If one of them causes a problem, show it with a failing case or a measurement. The maintainer decides, and an accepted change updates the ADR in the same commit as the code.
- Dependencies go one way: the demo uses both libraries, `flutter_lane_store` builds on `lane_store`, and `lane_store` knows about neither of the others.
- `lane_store` is pure Dart and has no runtime package dependencies, not even `meta`.
- In the demo, only the UI imports Flutter. Domain, data, state and view model files import `lane_store` directly when they need it. `flutter_lane_store` is for the widgets, because it brings in Flutter.
- No third-party state management package is allowed anywhere, not even as a dev dependency.
- Before adding an abstraction, check whether an existing one is enough. The public API grows only for a concrete use case.
- `context.select` and `context.read` are the only extension methods.

## Code

- Widgets are small, `const` where possible, and select their own data, so a change rebuilds only the widgets that show it.
- The public API of both libraries is documented, and every test is committed together with the code it checks.

## Commits and text

- Commit messages follow Conventional Commits. The scope is optional, as in `feat(lane_store): ...` or `docs: ...`.
- Every commit builds and passes the tests on its own. Only the maintainer pushes and merges.
- Everything is in English. Code, comments, docs and commit messages make sense without outside context, and refer only to files in this repository or to public links.
- In Markdown files, every paragraph and list item is one line.
