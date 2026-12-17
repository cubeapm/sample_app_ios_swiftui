import NewRelic
import SwiftUI

@main
struct CubeShopApp: App {
    @State private var shop = Shop()

    init() {
        startNewRelic()
        ScenarioNotifications.observe()
    }

    private func startNewRelic() {
        let info = Bundle.main.infoDictionary ?? [:]
        let token = info["NewRelicAppToken"] as? String ?? ""
        let collector = info["NewRelicCollectorAddress"] as? String ?? ""
        guard !token.isEmpty, !collector.isEmpty else {
            log.warning("New Relic is not configured: set NEW_RELIC_APP_TOKEN and NEW_RELIC_COLLECTOR_ADDRESS in Config/Local.xcconfig")
            return
        }
        // Api.swift uses async/await URLSession calls, which the agent records
        // only with this flag.
        NewRelic.enableFeatures(.NRFeatureFlag_SwiftAsyncURLSessionSupport)
        // Send everything (data and crash reports) to CubeAPM.
        NewRelic.start(withApplicationToken: token, andCollectorAddress: collector, andCrashCollectorAddress: collector)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(shop)
        }
    }
}
