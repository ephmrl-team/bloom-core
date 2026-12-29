# bloom-core — reference notes

Optional detail behind [`AGENTS.md`](../AGENTS.md). Nothing here overrides the invariants there; this file
exists so the rules loaded in every session stay short.

## Toolchain facts

- Xcode 26+, Swift tools 6.2 manifest, `SWIFT_VERSION = 5.0` language mode.
- Platforms: `.iOS(.v26)`, `.macOS(.v15)`. No UIKit, AppKit or SwiftUI views in the package.
- `Package.swift` enables `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` via `.defaultIsolation(MainActor.self)`,
  `.swiftLanguageMode(.v5)`, `MemberImportVisibility` and `StrictConcurrency`.
- Dependencies: `swift-collections` (`DequeModule`, from 1.6.0), `Bip39.swift` (`Bip39`, from 0.2.0) and the
  binary target `BloomRoot` built locally from `bloom-root` master (`b179907`) into
  `Binaries/BloomRoot.xcframework` via the `mobile` gomobile facade (iOS device, iOS Simulator, macOS arm64+x86_64);
  local `Binaries/` is ignored.
- `BloomRoot` is an implementation detail: host apps import only `BloomCore`.
- Host apps keep `Localizable.xcstrings`; `String(localized:)` resolves against `Bundle.main` in the app.

## Commands

```bash
# macOS build
swift build

# Unit tests (macOS)
swift test

# Strict-concurrency macOS build and tests through Xcode
xcodebuild -scheme BloomCore -destination 'platform=macOS' \
  SWIFT_STRICT_CONCURRENCY=complete CODE_SIGNING_ALLOWED=NO test

# iOS generic build
xcodebuild -scheme BloomCore -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build

# Verify everything
./Scripts/verify.sh
```

## Layout

- `Sources/BloomCore/Bloom/App/` — `AppMode`, `AppEnvironment`.
- `Sources/BloomCore/Bloom/State/` — API protocol, BloomRoot client/operations/observers/models, `BloomManager`,
  `MessagesStore`, mocks (`#if DEBUG`), push coordinator, ordering, mnemonic, network monitor.
  Operations cover auth, chats, messages, attachments, deletions, drafts, unsent retry, encrypted media,
  moderation, presence, push and user profiles/avatars. Models mirror bloom-root JSON (`snake_case`, ISO 8601,
  base64 `Data` for media waveforms/thumbnails).
- `Sources/BloomCore/Bloom/Features/` — message grouping/rows, chat export, fingerprint trust, storage usage,
  phrase unlock, username rules, report reasons.
- `Sources/BloomCore/Bloom/Helpers/` and `Extensions/` — Keychain, iCloud Keychain, initials, logger, string/emoji.
- `Tests/BloomCoreTests/` — Swift Testing suites plus `Support/` fixtures and `FakeAPI`.

## Testing notes

- Unit tests are deterministic and fast, with no network, no production Keychain service name and no real
  clock or randomness — inject small protocols.
- `BloomRoot` access goes behind a protocol (`BloomAPI.swift`) so tests use `FakeAPI`.
- On macOS the login keychain does not expose `kSecAttrAccessible` through `SecItemCopyMatching`; the
  accessibility assertion runs on iOS only. The write attributes stay identical on both platforms.
- Coverage target for new non-UI logic: ≥ 80 %.

## Commit messages

Single-line subject, English, imperative mood, capitalized first word (`Add`, `Fix`, `Show`, `Split`,
`Remove`…), ≤ 72 characters, no trailing period, no Conventional Commits prefixes, no ticket numbers. Use the
body (blank line, wrapped at 72 columns, bullets with `-`) only for the reason behind a non-obvious change,
verification commands, before/after numbers, or what was not verified.

## Dependencies and history

- Prefer the platform SDK. A new package needs maintainer approval, a version range, a GPLv3-compatible
  license and a note about the data it can access.
- Do not commit `DerivedData/`, `build/`, `*.xcuserstate`, `xcuserdata/`, `*.xcresult`, signing material or
  `BloomRoot.xcframework`/`BloomRoot.xcframework.zip`. Commit `Package.resolved` when it changes.
- `README.md` is the user-facing setup and limitations reference; update it when behavior changes.
