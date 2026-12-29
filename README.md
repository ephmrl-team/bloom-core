# bloom-core

Platform-independent Swift logic and tests shared by Bloom-iOS and Bloom-macOS. The package exposes a single
library product, `BloomCore`, for iOS 26+ and macOS 15+.

## Requirements

- Xcode 26+ (Swift 6.2 toolchain, Swift 5 language mode).
- The `BloomRoot` binary target is the local `Binaries/BloomRoot.xcframework` (iOS device, iOS Simulator,
  macOS arm64+x86_64), built from `bloom-root` master (`b179907`) with
  `gomobile bind -target=ios,iossimulator,macos` over a `mobile` facade package wrapping the protobuf
  `client` packages. `Binaries/` is ignored, so build it before `swift build`.
- No Homebrew or iOS Simulator is used locally; macOS builds and tests run on `platform=macOS`, iOS builds use
  `-destination 'generic/platform=iOS'`.

## Commands

```bash
swift build
swift test
./Scripts/verify.sh
```

`./Scripts/verify.sh` runs AGENTS.md length, file-size and security checks, SwiftFormat, SwiftLint, the macOS
build, strict-concurrency build, `BloomCoreTests` and the generic iOS build.

## Layout

- `Sources/BloomCore/` — API protocol, BloomRoot client, models, `BloomManager`, `MessagesStore`, mocks,
  message grouping, export, fingerprint trust, storage usage, mnemonic/keychain helpers.
- `bloom-root` master (protobuf client boundary) features are exposed through `BloomAPI`, `BloomRootClient` and `BloomManager`:
  encrypted media upload/download/quota/files, attachment messages, asynchronous link previews, voice metadata,
  drafts, persisted unsent messages, message/chat deletion with listener events, avatar upload, user lookup by
  username and profile avatars. `MessagesStore` tracks the composer preview and starts it before a text send so
  bloom-root can snapshot whatever is ready without delaying the send; it also handles attachments, deletion
  events, drafts and restoring unsent rows.
- `Tests/BloomCoreTests/` — Swift Testing suites and shared `FakeAPI`/fixtures.
- `docs/` — reference, security and agent rules.

`BloomRoot` stays an implementation detail; host apps import only `BloomCore`. User-facing strings resolve
from the host app's `Localizable.xcstrings`.

See [AGENTS.md](AGENTS.md) and [docs/reference.md](docs/reference.md) for the full rules.
