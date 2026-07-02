# Developer Cleaner

<img src="logo.png" width="250">

**Developer Cleaner** is a lightweight macOS tool designed for Apple platform developers. It helps identify and clean unused resources on a macOS machine, making it easier to manage storage. The app provides insights into resource usage and allows users to delete or erase unnecessary files efficiently.

## Features

- List all available iOS, visionOS, watchOS, and tvOS simulators and runtimes
- Filter simulators by different categories (Default, Playground, Previews, IB Support, Test)
- View simulator details such as OS version, storage usage, availability, and state
- Delete or erase simulators to free up space
- Delete unavailable simulators to optimize storage
- Delete runtimes to remove unused resources
- **Manage, erase, or delete simulators that Xcode creates under the hood** — such as those spun up for Swift Playgrounds, SwiftUI Previews, and Interface Builder support. These hidden simulators are **not** listed in Xcode's own **Devices and Simulators** window, so Developer Cleaner gives you visibility and control over storage they consume that would otherwise be impossible to reclaim through Xcode alone.

## Safe & Native by Design

Developer Cleaner is built to be safe and non-invasive:

- **No disk access required.** The app does not scan, read, or write to your file system directly, so it never needs Full Disk Access or any special file permissions.
- **Uses the native `xcrun` command.** All erase and delete operations are performed through Apple's official `xcrun simctl` command-line tooling. This is the same native, first-party mechanism Xcode uses under the hood, ensuring simulators and runtimes are removed cleanly and safely — no manual file deletion or risky workarounds.

## Requirements

- macOS (latest version recommended)
- Xcode installed with Command Line Tools

## Installation

### Option 1: Download from Releases

1. Go to the [Releases](https://github.com/hamtiko/DeveloperCleaner/releases) section.
2. Download the latest `.zip` file containing the `.app`.
3. Extract the zip and move the `.app` to your Applications folder.
4. On first launch, macOS may warn about an unverified developer.
   - To bypass this, go to **System Settings > Privacy & Security** and allow the app to run.

### Option 2: Clone the Repository

1. Clone the repository:
   ```sh
   git clone https://github.com/hamtiko/DeveloperCleaner.git
   cd DeveloperCleaner
   ```
2. Open the project in Xcode.
3. Build and run the application.

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository.
2. Create a feature branch (`git checkout -b feature-name`).
3. Commit your changes (`git commit -m 'Add new feature'`).
4. Push to the branch (`git push origin feature-name`).
5. Open a pull request.

## License

This project is licensed under the MIT License. See the `LICENSE` file for more details.

## Contact

For any issues or feature requests, feel free to open an issue on GitHub.

