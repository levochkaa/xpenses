# xpenses agent instructions

`CLAUDE.md` is a symlink to this file.

## Build and test

- `./build.sh build` (default), `./build.sh run [--ios 26|27 | --simulator-id UDID | --device] [-- app args]`, `./build.sh test`, `./build.sh archive --archive-path PATH`. It runs XcodeGen; `xpenses.xcodeproj` is generated and not in git. Edit `project.yml`, never the project.
- Simulators "xpenses 27" (iPhone 18 Pro Max, iOS 27.2) and "xpenses 26" (iPhone 17 Pro Max, iOS 26.5). Check on 27 first, then 26. Never open Simulator.app. Shut both down when the checks end (`device_close` with `shutdown`, or `xcrun simctl shutdown`); never leave them booted.
- A build with warnings is not done. `./build.sh` prints the count; the full log is in `.build/logs/xcodebuild`.
- Run SwiftFormat on every Swift file you touch: `swiftformat --config .swiftformat --cache ignore <files>`.
- Launch arguments (Debug): `-demo` (made-up data in memory, the real store untouched), `-demoCurrency RUB`, `-demoHistory 5000` (that many more demo transactions, to catch slowdowns; profile a Release build), `-tab analytics|transactions|settings`, `-openEditor "coffee 4.5"`, `-marketing lockscreen|homescreen|siri`, `-plus` (unlocks xpenses+), `-paywall` (opens the paywall), `-importCSV file [-importReplace]` and `-walletSetup file.json` (read once from the app's Documents, then deleted).
- App Store screenshots: `swift script/appstore/compose.swift script/appstore/sets.json <raw dir> <out dir>` frames 1320×2868 raw shots.
- Localization: classic `.strings`, keys are English. After adding UI text run `python3 script/missing_strings.py` and fill every language.

## Release

- Bump `CURRENT_PROJECT_VERSION` in `project.yml` above the last build in App Store Connect (2.0.0 shipped as 28), then `./build.sh archive --archive-path PATH`.
- Upload with `xcodebuild -exportArchive` (method `app-store-connect`, destination `upload`, automatic signing, `-authenticationKey*` from `fastlane/api_key.json`) under `PATH=/usr/bin:/bin:/usr/sbin:/sbin`: Homebrew's rsync breaks the IPA copy step ("exportArchive Copy failed"). `fastlane beta` hits the same error and numbers builds per version.
- Screenshots: `script/appstore/raws.py` captures the raws on "xpenses 27", `compose.swift` frames them; copy set B-clarity into `fastlane/screenshots/<locale>`, then `fastlane ios screenshots`; text with `fastlane ios meta`. The product page header and search results asset: render with `script/appstore/creative.swift`, upload with `docs/aso/tools/assets.py` (fastlane has no Asset Library support). Prepare the review submission yourself: attach the build, add new in-app purchases and subscriptions, fix what blocks adding the version. Only pressing Submit for Review is Lev's, unless he asks for this release to go to review in the thread; then submit it yourself.
- iPhone Duo screenshots (2853x2007, unfolded landscape) go through the Asset Library too: on the "xpenses Duo" simulator (iOS 27.2 iPhone19-4 runtime), unfold it (`agent-device fold open`), run `raws.py` with `DUO=<udid>` and `AGENT_DEVICE=<agent-device bound to it>`, compose with `compose.swift … duo`, upload with `assets.py duo <out>/B-clarity`.

## Website

- `site/` is xpenses.su (landing, terms, privacy, support), served by Caddy on the services droplet from `/var/www/xpenses.su`. Publish with `script/site/deploy.sh`. The app links to `/terms` and `/privacy`; App Store Connect uses `/`, `/support` and `/privacy`.

## Data rules

- The SwiftData models and `ModelConfiguration` must stay as in 1.x: changing them moves the store or the CloudKit schema and loses users' data. New settings go to iCloud key-value storage (`Budget`) or the App Group defaults. Subcategories are ordinary category records; the subcategory → parent links live in iCloud key-value storage (`Subcategories`), and `Library.topID` rolls a subcategory up to its parent for totals.
- All balance changes go through `Ledger`. Widgets and Live Activities read `SpendingSnapshot` from the App Group, written by `AppSync`.
- Everything runs on the device: CloudKit for sync, Foundation Models and on-device speech recognition. Only exchange rates come from the network.

## UI work

Read `DESIGN.md` for direction, then the `antislop` skills as the filter, and finish with the antislop Delivery Gate.

## Git

Work on a branch; commit each verified stage as `<type>(<scope>): <summary>` (`feature`, `fix`, `tech`, `docs`) with a `Co-authored-by:` trailer naming the model. Never push without Lev's word.
