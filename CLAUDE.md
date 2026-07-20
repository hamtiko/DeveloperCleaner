# Developer Cleaner

macOS app that surfaces and reclaims disk space used by Xcode simulators and simulator runtimes.

Its reason to exist: Xcode silently creates simulator devices in *separate simulator sets* for SwiftUI
Previews, Swift Playgrounds, Interface Builder, and unit tests. Those devices never appear in Xcode's
**Window ▸ Devices and Simulators**, so the space they consume is otherwise impossible to find. This app
enumerates every set and lets you delete or erase from any of them.

## Commands

```bash
# Build & test (same invocation CI uses)
xcodebuild test \
  -project DeveloperCleaner.xcodeproj \
  -scheme DeveloperCleaner \
  -destination 'platform=macOS' \
  -skipMacroValidation \
  CODE_SIGNING_ALLOWED=NO

# Lint — CI runs this with --strict, so any warning fails the build
xcrun swift-format lint --configuration .swift-format --recursive --strict \
  DeveloperCleaner DeveloperCleanerTests DeveloperCleanerUITests

# Auto-format in place
xcrun swift-format format --configuration .swift-format --recursive --in-place \
  DeveloperCleaner DeveloperCleanerTests DeveloperCleanerUITests
```

`-skipMacroValidation` is required — TCA and swift-dependencies use Swift macros that are blocked
non-interactively without it.

Don't run two `xcodebuild` invocations against this project concurrently. They share one
`SourcePackages` checkout in DerivedData, and racing package resolution fails with a bare
`The folder "artifacts" doesn't exist.` (exit 74). Let the first finish, or give the second its own
`-derivedDataPath`. The first run after a clean checkout resolves ~14 transitive packages and is slow.

Swift 6.0 (strict concurrency on), macOS 14.0 deployment target, Xcode project (not SwiftPM).
Sole external dependency: `swift-composable-architecture` 1.26.0+.

## Architecture

Strict one-directional layering. Every boundary is a protocol resolved through `swift-dependencies`:

```
View (SwiftUI)  →  Feature (@Reducer)  →  Manager  →  AnyExecutor  →  zsh -c "xcrun simctl …"
```

| Layer | Location | Notes |
|---|---|---|
| Views | `Features/*/[Name]View.swift` | Sidebar + table + footer; pure presentation |
| Reducers | `Features/*/[Name]Feature.swift` | TCA `@Reducer` + `@ObservableState`; all derived data lives in computed props on `State` |
| Managers | `Managers/` | Build `simctl` argument lists, decode JSON |
| Executor | `Wrappers/ProcessWrapper.swift` | The only place that spawns a process |
| DI | `DI/*+DI.swift` | One `DependencyKey` per protocol |

Two independent stores, switched by a segmented picker in `ContentView` — `SimulatorsFeature` and
`RuntimesFeature`. They don't share state.

### Adding a dependency

Follow the existing shape exactly: declare a `Sendable` protocol next to the implementation, then add a
`DI/Any[Name]+DI.swift` with a `private enum [Name]Key: DependencyKey` exposing `liveValue`, plus a
`DependencyValues` computed property. Reducers get it via `@Dependency(\.name)`.

## Conventions and constraints

**Never touch the filesystem to clean up.** Every destructive operation goes through `xcrun simctl`.
This is deliberate — it's why the entitlements file is empty and the app needs no Full Disk Access.
Don't introduce direct file deletion. (`SdkMapping` writes a cache to Application Support; that's the
only filesystem write, and it isn't a cleanup path.)

**Every destructive action requires a confirmation dialog.** Use the `ConfirmationDialogState` pattern
already in both reducers.

**Managers build a shell string, not an argv array.** `exec(arguments:)` joins arguments with spaces and
passes the result to `zsh -c`. Anything containing spaces must be pre-escaped — see the `rtSupport` case
in `SimulatorsPath`, which embeds `RT\\ Support`. Prefer simctl's short set names (`previews`,
`playgrounds`, `test`, `interfacebuilder`) over full paths where possible.

**Quick-select chips are toggles.** Each computes a candidate `Set<ID>`, then uses `isSubset(of:)` to
decide whether to `formUnion` or `subtract`. The matching `is…ChipActive` computed property drives the
highlight. Keep both in sync when adding a chip.

**Effects must reset `isLoading`.** Reducers set `state.isLoading = true` before a `.run` effect and rely
on the follow-up `.task` to clear it. Always attach `catch:` so a thrown error still sends `.task` —
otherwise the spinner hangs forever. `SimulatorsFeature` does this correctly; `RuntimesFeature` currently
does not.

**Tests** use swift-testing (`@Test`, `#expect`), not XCTest. Manager tests inject `AnyExecutorMock` via
`withDependencies` and assert on the exact argument array the manager built. Parameterize over
`path: [nil, "/some/path"]` for anything that takes a simulator-set path.

## Known rough edges

Pre-existing issues — worth knowing before you assume behavior is correct:

- `ProcessWrapper` discards the process exit status (`case .success(_)`) and never captures stderr, so a
  failed `simctl` command is indistinguishable from a successful one.
- `RuntimesFeature`'s effects have no `catch:` handlers, and its "delete all" confirmation text wrongly
  says "delete all unavailable simulators".
- `SimulatorsFeature.osBreakdown` hardcodes the `"iOS"` prefix for every platform;
  `RuntimesFeature.versionBreakdown` does proper platform detection and is the better model to copy.
- The `iOS17Count` / `quickSelectiOS17` quick-select is hardcoded to `hasPrefix("17")`.
- `FullDiskScanView` is an unreferenced `EmptyView()` stub.

## Reference

`DeveloperCleanerDesign.html` at the repo root is a static design reference for the current
Simulators/Runtimes screens. It is not built or shipped — treat it as a mockup to match, not code.
