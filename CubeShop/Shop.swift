import Foundation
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
    }

    func signOut() {
        log.info("signed out")
        user = nil
    }

    func add(_ product: Product) {
        cart[product, default: 0] += 1
        log.info("added \(product.name, privacy: .public) to cart")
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
        do {
            let order = try await Api.checkout(cart)
            cart = [:]
            log.info("order \(order.orderId, privacy: .public) placed")
            return order
        } catch let error as ApiError {
            let checkoutError = CheckoutError(underlying: error)
            log.error("\(checkoutError.localizedDescription, privacy: .public)")
            return nil
        } catch {
            log.error("checkout failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
