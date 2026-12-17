import Foundation
import NewRelic
import Observation

/// Checkout was rejected, e.g. because an item is out of stock.
struct CheckoutError: LocalizedError {
    let underlying: ApiError
    var errorDescription: String? { "checkout failed: \(underlying.localizedDescription)" }
}

/// App-wide state: who is signed in and what is in the cart.
@MainActor
@Observable
final class Shop {
    private(set) var user: String?
    private(set) var cart: [Product: Int] = [:]

    var cartTotal: Double {
        cart.reduce(0) { $0 + $1.key.price * Double($1.value) }
    }

    func signIn(_ username: String) {
        user = username
        log.info("signed in as \(username, privacy: .public)")
        NewRelic.setUserId(username)
    }

    func signOut() {
        log.info("signed out")
        NewRelic.setUserId(nil)
        user = nil
    }

    func add(_ product: Product) {
        cart[product, default: 0] += 1
        log.info("added \(product.name, privacy: .public) to cart")
        NewRelic.recordBreadcrumb("addToCart", attributes: ["productId": product.id, "productName": product.name])
    }

    func remove(_ product: Product) {
        cart[product] = nil
    }

    func clearCart() {
        cart = [:]
    }

    /// Places an order for everything in the cart. Returns the order, or nil if
    /// the backend rejected it (the reason is logged).
    func checkout() async -> Order? {
        log.info("checkout started: \(self.cart.count) items, total \(self.cartTotal)")
        NewRelic.logInfo("checkout started: \(cart.count) items, total \(cartTotal)")
        do {
            let order = try await Api.checkout(cart)
            NewRelic.recordCustomEvent(
                "Purchase",
                attributes: ["orderId": order.orderId, "amount": order.amount, "items": cart.values.reduce(0, +)])
            cart = [:]
            log.info("order \(order.orderId, privacy: .public) placed")
            NewRelic.logInfo("order \(order.orderId) placed")
            return order
        } catch let error as ApiError {
            let checkoutError = CheckoutError(underlying: error)
            log.error("\(checkoutError.localizedDescription, privacy: .public)")
            NewRelic.logError(checkoutError.localizedDescription)
            NewRelic.recordError(checkoutError, attributes: ["status": error.status, "cartTotal": cartTotal])
            return nil
        } catch {
            log.error("checkout failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
