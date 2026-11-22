<div align="center"><img src="xpenses/Assets.xcassets/AppIcon.appiconset/icon.png" alt="xpenses icon" width="128"></div>

# xpenses

An expense tracker for iPhone, written natively in SwiftUI. First commit was in January 2024; 2.0 (rewritten for iOS 26) shipped in November 2026. This repo is published as an example of a complete shipping app—pull requests are not expected.

Created by [Lev Poznyakov](https://github.com/levochkaa)

[App Store](https://apps.apple.com/app/id6535679972) · [Website](https://xpenses.su)

![xpenses screenshots](docs/design/screenshots/B-clarity-en.jpg)

## Features

- Add expenses without opening the app: Siri, App Shortcuts, the Action Button, Control Center, Lock Screen and Home Screen widgets, and a Live Activity with today's total.
- Quick entry: type `coffee 4.5` to fill in amount, category, and note. Uses on-device Foundation Models and on-device speech recognition for voice entry.
- Categories with subcategories, monthly budget, and charts.
- Wallets in 300+ currencies (including crypto), transfers between currencies, and live exchange rates.
- Optional passcode lock with Face ID or Touch ID.
- Import from ZenMoney or any CSV; export to CSV.
- 35 languages.
- No account, no ads, no tracking. Everything runs on-device and syncs through your iCloud (CloudKit); only exchange rates use the network.
- xpenses+ (StoreKit 2 subscription or lifetime purchase) unlocks extra features.

## Tech

- iOS 26+, SwiftUI, SwiftData with CloudKit, iCloud key-value storage, App Group shared with widgets, WidgetKit, ActivityKit, App Intents, StoreKit 2, Foundation Models, and Speech.
- Generated with XcodeGen from `project.yml` (`xpenses.xcodeproj` is not in git).
- See [DESIGN.md](DESIGN.md) for the design direction and [AGENTS.md](AGENTS.md) for build notes.

## Building

Requires Xcode 26 or later and XcodeGen.

```sh
./build.sh build
./build.sh run   # simulator
./build.sh test
```

Launch with `-demo` to use sample data without touching the real store.

To run on a device, replace `DEVELOPMENT_TEAM`, the bundle IDs, the App Group (`group.com.levochkaa.xpenses.shared`), and the iCloud container (`iCloud.xpenses`) in `project.yml` and the entitlements files with your own.

## License

GPL-3.0. See [LICENSE](LICENSE).

The xpenses name, icon, and App Store screenshots are not covered by the license. Do not publish a copy under the xpenses name or with its icon.
