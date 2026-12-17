# New Relic Instrumentation

This branch contains code for New Relic instrumentation: the [New Relic iOS agent](https://docs.newrelic.com/docs/mobile-monitoring/new-relic-mobile-ios/get-started/introduction-new-relic-mobile-ios/) in the app, added with Swift Package Manager, and the [New Relic Node.js agent](https://docs.newrelic.com/docs/apm/agents/nodejs-agent/getting-started/introduction-new-relic-nodejs/) in the backend, both sending data to CubeAPM.

CubeAPM works with New Relic agents as described in [using CubeAPM with New Relic agents](https://docs.cubeapm.com/instrumentation#using-cubeapm-with-new-relic-agents).

## Configuration

1. In CubeAPM, open **Mobile > Settings > Apps** and click **Add App**. Enter a name (the service name the app's data is stored under) and an environment, and paste a new CubeAPM license key. Each app needs a license key of its own.
2. Copy [Config/Local.xcconfig.example](Config/Local.xcconfig.example) to `Config/Local.xcconfig` and set:
   - `NEW_RELIC_APP_TOKEN`: the license key from step 1.
   - `NEW_RELIC_COLLECTOR_ADDRESS`: the domain name of your CubeAPM server, e.g. `cubeapm.example.com`. The agent sends data to `https://<collector address>:443`.
3. In [docker-compose.yml](docker-compose.yml), set `NEW_RELIC_HOST` to the same domain name, then run `make backend` again.
4. Run `make run`.

For testing, **ngrok** can be used to obtain `NEW_RELIC_COLLECTOR_ADDRESS` with HTTPS support. Run `ngrok http 3130` to create a tunnel and use the domain name provided by ngrok for both `NEW_RELIC_COLLECTOR_ADDRESS` and `NEW_RELIC_HOST`.

## What gets sent

| Data               | How                                                                                                                                                                                         |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Network requests   | Automatic for URLSession. [Api.swift](CubeShop/Api.swift) uses `async`/`await` calls, which the agent records only with `NRFeatureFlag_SwiftAsyncURLSessionSupport`, enabled in [CubeShopApp.swift](CubeShop/CubeShopApp.swift). |
| Distributed traces | Automatic: the agent adds `traceparent` and `newrelic` headers to requests, so a checkout shows the app's request, the backend's `/checkout` and its call to `/payments/authorize` in one trace. |
| Handled errors     | `NewRelic.recordError()` in [Shop.swift](CubeShop/Shop.swift) (failed checkout) and [Scenarios.swift](CubeShop/Scenarios.swift).                                                            |
| Crashes            | Automatic. The report is sent when the app is launched again.                                                                                                                               |
| Logs               | `NewRelic.logInfo()` and the other `NewRelic.log*` functions. The agent does not read `os.Logger`.                                                                                          |
| User id            | `NewRelic.setUserId()` on sign-in and sign-out.                                                                                                                                             |
| Custom events      | `NewRelic.recordCustomEvent("Purchase", ...)` after a successful checkout.                                                                                                                  |
| Breadcrumbs        | `NewRelic.recordBreadcrumb("addToCart", ...)`.                                                                                                                                              |
| Sessions           | Automatic. A session ends when the app goes to the background.                                                                                                                              |

## Things to know

- Crashes are not recorded while Xcode's debugger is attached, because the debugger catches them first. To test crashes, launch the app from the home screen or with `make run`, not with Xcode's Run button.
- The agent sends data once a minute, and when the app goes to the background (`make background`).
- New Relic's setup guide adds a build phase that uploads dSYM files to New Relic. It is not needed with CubeAPM, so this project leaves it out.
- The license key is built into the app, as New Relic's application tokens are. Use a license key for this app only.

## Troubleshooting

If the app does not show up in CubeAPM, turn on the agent's logs by adding this before `NewRelic.start` in [CubeShopApp.swift](CubeShop/CubeShopApp.swift), and watch Xcode's console:

```swift
NRLogger.setLogLevels(NRLogLevelALL.rawValue)
```

For the backend, uncomment `NEW_RELIC_LOG=stdout` in [docker-compose.yml](docker-compose.yml) and run `docker compose logs backend`.

---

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
