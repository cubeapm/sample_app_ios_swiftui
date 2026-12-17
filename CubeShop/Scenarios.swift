import Foundation
import NewRelic

/// Everything the app can be asked to do on purpose, to show how each case looks
/// in CubeAPM. Each scenario can be run from the Scenarios tab or with a deep
/// link: cubeshop-ios-swiftui://scenario/<id> (see README).
enum Scenario: String, CaseIterable, Identifiable {
    case httpSuccess = "http-success"
    case httpNotFound = "http-not-found"
    case httpServerError = "http-server-error"
    case httpSlow = "http-slow"
    case httpTimeout = "http-timeout"
    case httpUnreachable = "http-unreachable"
    case checkoutSuccess = "checkout-success"
    case checkoutFailure = "checkout-failure"
    case signIn = "sign-in"
    case logs = "logs"
    case handledError = "handled-exception"
    case crash = "crash"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .httpSuccess: "Successful request"
        case .httpNotFound: "Not found"
        case .httpServerError: "Server error"
        case .httpSlow: "Slow request"
        case .httpTimeout: "Timeout"
        case .httpUnreachable: "Unreachable host"
        case .checkoutSuccess: "Checkout"
        case .checkoutFailure: "Failed checkout"
        case .signIn: "Sign in"
        case .logs: "Logs"
        case .handledError: "Handled error"
        case .crash: "Crash"
        }
    }

    var details: String {
        switch self {
        case .httpSuccess: "GET /products: 200."
        case .httpNotFound: "GET /products/999: 404."
        case .httpServerError: "GET /status/500: 500."
        case .httpSlow: "GET /delay/3000: 200 after 3 s."
        case .httpTimeout: "GET /delay/15000; the app gives up after 5 s."
        case .httpUnreachable: "GET https://unreachable.invalid: DNS fails."
        case .checkoutSuccess: "Buys Espresso Beans: backend calls payments."
        case .checkoutFailure: "Buys the sold-out mug: 409, handled error."
        case .signIn: "Signs in as demo-user."
        case .logs: "Writes one log at each level."
        case .handledError: "Catches a DecodingError."
        case .crash: "Calls fatalError. The report is sent on the next launch."
        }
    }
}

@MainActor
enum ScenarioRunner {
    /// Runs a scenario and returns a short description of what happened.
    static func run(_ scenario: Scenario, shop: Shop) async -> String {
        log.info("running scenario \(scenario.rawValue, privacy: .public)")
        switch scenario {
        case .httpSuccess:
            return await request { "Got \(try await Api.products().count) products" }
        case .httpNotFound:
            return await request { try await Api.product(id: 999).name }
        case .httpServerError:
            return await request { _ = try await Api.get(path: "/status/500"); return "OK" }
        case .httpSlow:
            return await request { _ = try await Api.get(path: "/delay/3000"); return "OK" }
        case .httpTimeout:
            return await request { _ = try await Api.get(path: "/delay/15000"); return "OK" }
        case .httpUnreachable:
            return await request { _ = try await Api.get(url: URL(string: "https://unreachable.invalid/")!); return "OK" }
        case .checkoutSuccess:
            return await checkout(productId: 1, shop: shop)
        case .checkoutFailure:
            return await checkout(productId: 4, shop: shop)
        case .signIn:
            shop.signIn("demo-user")
            return "Signed in as demo-user"
        case .logs:
            log.debug("debug log from the logs scenario")
            log.info("info log from the logs scenario")
            log.warning("warning log from the logs scenario")
            log.error("error log from the logs scenario")
            // The agent does not read os.Logger; send logs with its log API.
            NewRelic.logDebug("debug log from the logs scenario")
            NewRelic.logInfo("info log from the logs scenario")
            NewRelic.logWarning("warning log from the logs scenario")
            NewRelic.logError("error log from the logs scenario")
            // A log with attributes of its own.
            NewRelic.logAttributes([
                "level": "INFO", "message": "log with attributes", "scenario": "logs", "attempt": 1,
            ])
            return "Wrote 5 logs"
        case .handledError:
            do {
                _ = try JSONDecoder().decode(Int.self, from: Data("not a number".utf8))
                return "No error"
            } catch {
                log.warning("could not parse quantity: \(error.localizedDescription, privacy: .public)")
                NewRelic.recordError(error, attributes: ["input": "not a number"])
                return "Caught \(type(of: error))"
            }
        case .crash:
            // Deferred so the crash happens outside this call, like a real bug in
            // a tap handler.
            DispatchQueue.main.async {
                fatalError("Sample crash from the crash scenario")
            }
            return "Crashing"
        }
    }

    private static func request(_ block: () async throws -> String) async -> String {
        do {
            return try await block()
        } catch {
            log.warning("request failed: \(error.localizedDescription, privacy: .public)")
            return "Failed: \(error.localizedDescription)"
        }
    }

    private static func checkout(productId: Int, shop: Shop) async -> String {
        await request {
            shop.clearCart()
            shop.add(try await Api.product(id: productId))
            if let order = await shop.checkout() {
                return "Order \(order.orderId) placed"
            }
            return "Checkout failed"
        }
    }
}
