import SwiftUI

@main
struct CubeShopApp: App {
    @State private var shop = Shop()

    init() {
        ScenarioNotifications.observe()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(shop)
        }
    }
}
