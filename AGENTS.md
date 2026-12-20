# AGENTS.md — bloom-core

Rules for agents working here — hard rules unless marked "prefer". Deeper notes live in `docs/` (start with `docs/reference.md`):

## Where to look first

`docs/reference.md` (toolchain, commands, CI) · `docs/security.md` (mnemonic, Keychain, logging)

## Project

- Swift Package `BloomCore`, single library product `BloomCore`, platforms `.iOS(.v26)` and `.macOS(.v15)`.
- No `import UIKit`, no `import AppKit`, no SwiftUI views. Core logic stays platform-independent;
  host apps localize with their own `Localizable.xcstrings` via `String(localized:)`.
- The `BloomRoot` binary target is fetched from the public `bloom-root` release asset (`Binaries/` is ignored)
  and is an implementation detail. Clients import only `BloomCore`; validate its payloads and log decode failures.
- Swift 5 language mode with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and strict concurrency complete
  (set in `Package.swift`): everything is main-actor unless marked otherwise. Move parsing, crypto, audio
  and I/O off it with `nonisolated`, an `actor` or `@concurrent`.
- State: `@Observable`. Never add `ObservableObject`, `@Published` or Combine.
- Dependencies: `swift-collections` (`DequeModule`), `Bip39.swift` (`Bip39`), `BloomRoot`. No new dependency
  without maintainer approval and a GPLv3-compatible license.
- Scripts live in `Scripts/` only; artefacts go to `build/`. No Homebrew on this legacy Intel Mac: use
  installed tools or official upstream tarballs unpacked outside the repository.

## Code style

- One primary type per file, named after the file. Models in `State/Models/`, extensions in
  `Extensions/<Type>+<Purpose>.swift`.
- Limits: file ≤ 250 lines (soft 150), type ≤ 200, function ≤ 40 (soft 25), `body` ≤ 50 (soft 30),
  parameters ≤ 6 (soft 4), nesting ≤ 4. Extract a helper instead of growing a file.
- 4-space indent, ≤ 120 columns, no trailing whitespace. `private` by default, `let` over `var`,
  early `guard` exits, no commented-out code except deliberately parked feature stubs.
- No `print(`, no `NSLog(`: use `os.Logger` (`Extensions/Logger+Bloom.swift`). No `!`, `try!`, `as!`,
  `fatalError` outside tests and previews.
- User-facing strings use `String(localized:)` so host apps resolve them from their catalogs.
- Public API is explicit: expose only what host apps need; keep the rest internal.

## Security

- Never log, print or paste secrets; only the recovery key may sync via the dedicated iCloud Keychain store.
- Never log `error` or `localizedDescription` with `privacy: .public`; log errors with `.private`.
- Library code must not use `UserDefaults.standard`; inject `UserDefaults` instead.
- Keychain writes use `ThisDeviceOnly` locally; the iCloud recovery key uses `WhenUnlocked` and
  `kSecAttrSynchronizable`, with typed errors instead of swallowing them.
- Service names: `pw.bloomapp.auth` for the local database key, `pw.bloomapp.icloud` for the synced
  recovery key. Do not rename an existing service or account without a migration plan.
- ATS stays on. No new permissions, SDKs, endpoints or entitlements without asking first.
- Do not weaken Keychain or biometric handling, and do not claim protections the code does not implement.

## Scope and tests

- Touch only the files the task needs. No drive-by refactors, renames or reformatting.
- Add tests only when asked or for a bug fix (bug fixes ship a regression test); unit tests use Swift Testing
  in `Tests/BloomCoreTests/`.
- Tests must not use `Task.sleep`; inject delays (pass `0` for `MessagesStore` retries) and await tasks or poll
  with `eventually`.
- Never change deployment targets, Swift version or actor-isolation defaults unless asked.

## Git

- **Run `git commit` or `git push` only when the maintainer explicitly asks in the current task.** Never
  `git push --force`, rewrite history or discard work you did not create.

## Autonomous pipeline — run it yourself on every task

1. Read the `docs/*.md` above, then the target files. Edit only what the task needs.
2. Run `./Scripts/verify.sh` (AGENTS.md length, file sizes, security audit, swiftformat, `swiftlint --strict`,
   macOS build + strict concurrency + `BloomCoreTests`, iOS generic build) and fix every failure until it exits 0.
3. Report changed files, the result of each command, what was not verified, whether `README.md` changed.

**No simulator locally, ever.** Builds use `-destination 'generic/platform=iOS'`; macOS builds and tests use
`-destination 'platform=macOS'`. CI may run unit tests on a simulator.
