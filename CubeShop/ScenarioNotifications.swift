import Foundation

extension Notification.Name {
    static let runScenario = Notification.Name("runScenario")
}

/// Lets scripts run scenarios on the simulator. Deep links make iOS ask "Open in
/// CubeShop?" every time, so scripts post a Darwin notification instead:
///
///     xcrun simctl spawn booted notifyutil -p com.cubeapm.cubeshop.ios.swiftui.scenario.<id>
///
/// (`make scenario S=<id>` does this.)
enum ScenarioNotifications {
    static let prefix = "com.cubeapm.cubeshop.ios.swiftui.scenario."

    /// Starts listening. Each notification is re-posted on the main thread as
    /// `.runScenario` with the scenario id as the object.
    static func observe() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        for scenario in Scenario.allCases {
            CFNotificationCenterAddObserver(
                center, nil,
                { _, _, name, _, _ in
                    guard let name = name?.rawValue as String? else { return }
                    let id = String(name.dropFirst(ScenarioNotifications.prefix.count))
                    Task { @MainActor in
                        NotificationCenter.default.post(name: .runScenario, object: id)
                    }
                },
                (prefix + scenario.rawValue) as CFString, nil, .deliverImmediately)
        }
    }
}
