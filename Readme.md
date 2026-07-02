# Developer Cleaner

<img src="logo.png" width="250">

**Developer Cleaner** is a lightweight macOS app for Apple platform developers. Over time, Xcode accumulates gigabytes of simulators and runtimes across iOS, iPadOS, visionOS, watchOS, and tvOS — much of it hidden and never surfaced by Xcode's own tools. Developer Cleaner gives you a clear, at‑a‑glance view of what's taking up space and lets you reclaim it safely, without ever touching your files by hand.

## Why Developer Cleaner?

- **See the hidden storage.** Xcode silently creates simulator devices behind the scenes for Swift Playgrounds, SwiftUI Previews, Interface Builder, and unit tests. These devices are **not shown** in Xcode's **Window ▸ Devices and Simulators** panel, so the space they consume is normally impossible to find or reclaim through Xcode alone. Developer Cleaner surfaces them all.
- **Understand your usage.** View storage per simulator, a breakdown by OS version, and running totals so you know exactly what you're freeing up before you act.
- **Clean up in seconds.** Delete or erase individual simulators, whole categories, unavailable devices, or unused runtimes with a couple of clicks.

## Features

### Simulators

- List every simulator across iOS, iPadOS, visionOS, watchOS, and tvOS.
- Browse simulators by category:
  - **Default** – the standard simulators managed by Xcode.
  - **Playground** – devices created for Swift Playgrounds.
  - **Previews** – devices created for SwiftUI Previews.
  - **IB Support** – devices created for Interface Builder.
  - **Test** – devices created for running unit/UI tests.
  - **RT Support** – additional runtime‑support devices.
- Inspect each simulator's OS version, storage usage, availability, and state (booted/shutdown).
- **Delete** simulators to remove them entirely, or **Erase** them to wipe their data while keeping the device.
- **Quick select** helpers to instantly target common cleanup candidates:
  - Unavailable simulators
  - Tiny simulators (under 100 MB)
  - Older‑OS simulators
- One‑click actions to **delete all unavailable simulators** or **erase all simulators**.
- A storage summary showing total usage, your current selection, and a per‑OS breakdown.

### Runtimes

- List all installed simulator runtimes with their version, size, and last‑used date.
- Delete individual runtimes or remove them all to free up significant space.

## Safe & Native by Design

Developer Cleaner is intentionally non‑invasive:

- **No disk access required.** The app never scans, reads, or writes to your file system directly, so it doesn't need Full Disk Access or any special file permissions.
- **Powered by Apple's own tooling.** Every list, delete, and erase operation runs through the official [`xcrun simctl`](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device) command line — the exact same native, first‑party mechanism Xcode uses under the hood. There's no manual file deletion and no risky workarounds.
- **Confirmation before every destructive action.** You're always asked to confirm before anything is deleted or erased, so nothing happens by accident.

## Requirements

- macOS (latest version recommended)
- Xcode installed, with Command Line Tools available (provides `xcrun` and `simctl`)

## Installation

### Option 1: Download from Releases

1. Open the [Releases](https://github.com/hamtiko/DeveloperCleaner/releases) page.
2. Download the latest build. Two formats are provided:
   - **`.dmg`** – open it and drag **Developer Cleaner** into your **Applications** folder.
   - **`.zip`** – unzip it and move **Developer Cleaner.app** to your **Applications** folder.
3. On first launch, macOS may warn that the app is from an unidentified developer, because
   these builds are not yet signed or notarized by Apple.
   - To allow it, open **System Settings ▸ Privacy & Security**, scroll to the security notice, and click **Open Anyway**.

### Option 2: Build from Source

1. Clone the repository:
   ```sh
   git clone https://github.com/hamtiko/DeveloperCleaner.git
   cd DeveloperCleaner
   ```
2. Open `DeveloperCleaner.xcodeproj` in Xcode.
3. Select the **DeveloperCleaner** scheme and press **Run** (⌘R).

## Usage

1. Launch the app and choose a simulator **category** to explore (Default, Playground, Previews, IB Support, Test, or RT Support).
2. Review each simulator's storage, OS version, and state, and use the **quick select** chips or manual selection to pick what you want to clean.
3. Choose **Delete** (remove the device) or **Erase** (wipe its data), and confirm the prompt.
4. Switch to the **Runtimes** view to remove any simulator runtimes you no longer need.

## Contributing

Contributions are welcome! To get started:

1. Fork the repository.
2. Create a feature branch: `git checkout -b feature-name`
3. Commit your changes: `git commit -m "Add new feature"`
4. Push the branch: `git push origin feature-name`
5. Open a pull request describing your changes.

## License

This project is licensed under the MIT License. See the [`LICENSE`](LICENSE) file for details.

## Contact

For issues or feature requests, please [open an issue](https://github.com/hamtiko/DeveloperCleaner/issues) on GitHub.
