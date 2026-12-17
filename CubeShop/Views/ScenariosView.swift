import SwiftUI

struct ScenariosView: View {
    @Environment(Shop.self) private var shop
    @State private var results: [Scenario: String] = [:]

    var body: some View {
        NavigationStack {
            List(Scenario.allCases) { scenario in
                Button {
                    results[scenario] = "Running…"
                    Task { results[scenario] = await ScenarioRunner.run(scenario, shop: shop) }
                } label: {
                    VStack(alignment: .leading) {
                        Text(scenario.title).foregroundStyle(.primary)
                        Text(results[scenario] ?? scenario.details).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("scenario-\(scenario.id)")
            }
            .navigationTitle("Scenarios")
        }
    }
}
