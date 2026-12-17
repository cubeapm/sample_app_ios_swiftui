# iOS SwiftUI Instrumentation

This is a sample app to demonstrate how to instrument an iOS app written in Swift (SwiftUI) with **New Relic**, sending the data to [CubeAPM](https://cubeapm.com). It is a small shop, CubeShop, that talks to a bundled backend, plus a Scenarios screen that triggers each case mobile monitoring should show: slow and failed requests, handled errors, crashes, logs, and more.

The code is organized into multiple branches. The main branch has the app without any instrumentation. Other branches then build upon the main branch to add specific instrumentations as below:

| Branch                                                                         | Instrumentation | Code changes for instrumentation                                                                  |
| ------------------------------------------------------------------------------ | --------------- | ------------------------------------------------------------------------------------------------- |
| [main](https://github.com/cubeapm/sample_app_ios_swiftui/tree/main)            | None            | -                                                                                                 |
| [newrelic](https://github.com/cubeapm/sample_app_ios_swiftui/tree/newrelic)    | New Relic       | [main...newrelic](https://github.com/cubeapm/sample_app_ios_swiftui/compare/main...newrelic)      |

# Setup

You need:

- A Mac with [Xcode](https://developer.apple.com/xcode/) 16 or later. If `xcodebuild` reports that it needs Xcode, run `sudo xcode-select -s /Applications/Xcode.app`.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen), which generates the Xcode project from [project.yml](project.yml): `brew install xcodegen`.
- [Docker](https://docs.docker.com/get-docker/) to run the backend.

Clone this repository and go to the project directory. Then run the following commands:

```shell
# Start the backend on port 8000
make backend

# Generate the project, build the app, and launch it on the iPhone 17 simulator
make run
```

To use another simulator, add `DEVICE="iPhone 16"` (any name from `xcrun simctl list devices available`) to the `make` commands.

To work in Xcode instead, run `make generate` and open `CubeShop.xcodeproj`. Run `make generate` again after changing `project.yml`.

Run `make help` to list all the commands.

## Running on a device

The simulator reaches the backend at `http://localhost:8000`. On a device, copy [Config/Local.xcconfig.example](Config/Local.xcconfig.example) to `Config/Local.xcconfig`, set `BACKEND_URL` to your Mac's address on the local network, and set up code signing for your team in Xcode.

# What is in the app

| Screen    | What it does                                                                     |
| --------- | -------------------------------------------------------------------------------- |
| Shop      | Lists products (`GET /products`). Tap one to open it (`GET /products/{id}`).     |
| Cart      | Checks out (`POST /checkout`). The backend then calls its own payments endpoint. |
| Account   | Signs in with any username.                                                      |
| Scenarios | Runs each scenario below.                                                        |

## Scenarios

Every scenario can be run from the Scenarios screen, with a deep link, or from a script:

```shell
# Deep link, e.g. from Safari or the command line. iOS asks "Open in CubeShop?" first.
xcrun simctl openurl booted "cubeshop-ios-swiftui://scenario/http-server-error"

# From a script, without the question (simulator only)
make scenario S=http-server-error
# which runs
xcrun simctl spawn booted notifyutil -p com.cubeapm.cubeshop.ios.swiftui.scenario.http-server-error
```

| Id                  | What happens                                                                           |
| ------------------- | -------------------------------------------------------------------------------------- |
| `http-success`      | `GET /products` returns 200.                                                           |
| `http-not-found`    | `GET /products/999` returns 404.                                                       |
| `http-server-error` | `GET /status/500` returns 500.                                                         |
| `http-slow`         | `GET /delay/3000` returns 200 after 3 seconds.                                         |
| `http-timeout`      | `GET /delay/15000`; the app gives up after 5 seconds.                                  |
| `http-unreachable`  | `GET https://unreachable.invalid/` fails to resolve the host.                          |
| `checkout-success`  | Buys Espresso Beans. The backend calls its payments endpoint, then returns 200.        |
| `checkout-failure`  | Buys the sold-out Limited Edition Mug. The backend returns 409 and the app handles it. |
| `sign-in`           | Signs in as `demo-user`.                                                               |
| `logs`              | Writes one log at each level: debug, info, warning, error.                             |
| `handled-exception` | Catches a `DecodingError`.                                                             |
| `crash`             | Calls `fatalError`, so the app crashes.                                                |

# Backend

The [backend](backend/server.js) is a small Express app, started by `make backend` (`docker compose up`). Besides the shop API it has endpoints that return a chosen outcome, which the scenarios use:

| Endpoint             | Response                              |
| -------------------- | ------------------------------------- |
| `GET /status/{code}` | Responds with that status code.       |
| `GET /delay/{ms}`    | Responds with 200 after that many ms. |

To run it without Docker: `cd backend && npm install && npm start`.

# Project layout

```
project.yml                     XcodeGen project definition
Config/                         Build settings (BACKEND_URL)
CubeShop/
  CubeShopApp.swift             App entry point
  Api.swift                     HTTP client for the backend (URLSession)
  Shop.swift                    Signed-in user, cart, checkout
  Scenarios.swift               The scenarios and what each one does
  ScenarioNotifications.swift   Runs scenarios from scripts
  Views/                        SwiftUI screens
backend/                        Express backend
```

# Contributing

Please feel free to raise PR for any enhancements - additional scenarios, library version updates, documentation updates, etc.
