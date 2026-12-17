import SwiftUI

struct ContentView: View {
    @Environment(Shop.self) private var shop
    @State private var deepLinkResult: String?

    var body: some View {
        TabView {
            Tab("Shop", systemImage: "house") { ProductsView() }
                .accessibilityIdentifier("tab-products")
            Tab("Cart", systemImage: "cart") { CartView() }
                .accessibilityIdentifier("tab-cart")
            Tab("Account", systemImage: "person.crop.circle") { AccountView() }
                .accessibilityIdentifier("tab-account")
            Tab("Scenarios", systemImage: "wrench.and.screwdriver") { ScenariosView() }
                .accessibilityIdentifier("tab-scenarios")
        }
        // cubeshop-ios-swiftui://scenario/<id> runs a scenario and shows the outcome.
        .onOpenURL { url in
            guard url.scheme == "cubeshop-ios-swiftui", url.host == "scenario" else { return }
            run(url.lastPathComponent)
        }
        // Scripts use a notification instead (see ScenarioNotifications).
        .onReceive(NotificationCenter.default.publisher(for: .runScenario)) { notification in
            run(notification.object as? String ?? "")
        }
        .overlay(alignment: .bottom) {
            if let deepLinkResult {
                Text(deepLinkResult)
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 80)
                    .accessibilityIdentifier("deep-link-result")
                    .onTapGesture { self.deepLinkResult = nil }
            }
        }
    }

    private func run(_ id: String) {
        guard let scenario = Scenario(rawValue: id) else { return }
        Task {
            let outcome = await ScenarioRunner.run(scenario, shop: shop)
            deepLinkResult = "\(scenario.title): \(outcome)"
        }
    }
}
