# Notes for coding agents

This file is for automated agents driving the sample app. See README.md for the full description.

## Run the app

Requires macOS with Xcode, XcodeGen (`brew install xcodegen`) and Docker.

```shell
make backend   # backend on localhost:8000; check with: curl localhost:8000/health
make run       # generates the project, builds, boots the iPhone 17 simulator, installs and launches
```

If `xcodebuild` says it requires Xcode but the active developer directory is the Command Line Tools, prefix commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`. Pick another simulator with `DEVICE="<name>"`.

## Run scenarios without the UI

```shell
make scenario S=<id>
```

Ids are listed in README.md (section Scenarios). Do not use `xcrun simctl openurl` from scripts: iOS shows an "Open in CubeShop?" prompt for every deep link, and the scenario does not run until someone taps Open. `make scenario` posts a Darwin notification instead.

The app logs each scenario and its outcome:

```shell
xcrun simctl spawn "iPhone 17" log show --last 5m --info --predicate 'subsystem == "com.cubeapm.cubeshop.ios.swiftui"'
```

`crash` ends the process. Launch the app again with `xcrun simctl launch "iPhone 17" com.cubeapm.cubeshop.ios.swiftui`.

Send the app to the background with `make background` (it opens the Settings app).

## UI automation

Controls have accessibility identifiers: `tab-products`, `tab-cart`, `tab-account`, `tab-scenarios`, `product-<id>`, `add-to-cart`, `checkout`, `checkout-status`, `username`, `sign-in`, `sign-out`, `scenario-<id>`, `deep-link-result`.
