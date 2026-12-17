import SwiftUI

private func price(_ value: Double) -> String {
    value.formatted(.currency(code: "USD"))
}

struct ProductsView: View {
    @State private var products: [Product]?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Group {
                if let products {
                    List(products) { product in
                        NavigationLink(value: product) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(product.name)
                                    Text(product.description).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(price(product.price))
                            }
                        }
                        .accessibilityIdentifier("product-\(product.id)")
                    }
                } else if let error {
                    Text("Could not load: \(error)\nIs the backend running?").padding()
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("CubeShop")
            .navigationDestination(for: Product.self) { ProductView(id: $0.id) }
            .task {
                do { products = try await Api.products() } catch { self.error = error.localizedDescription }
            }
        }
    }
}

struct ProductView: View {
    let id: Int
    @Environment(Shop.self) private var shop
    @State private var product: Product?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let product {
                Text(product.name).font(.title2)
                Text(product.description)
                Text(price(product.price)).font(.headline)
                Button("Add to cart") { shop.add(product) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("add-to-cart")
            } else if let error {
                Text("Could not load: \(error)")
            } else {
                ProgressView()
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .task {
            do { product = try await Api.product(id: id) } catch { self.error = error.localizedDescription }
        }
    }
}

struct CartView: View {
    @Environment(Shop.self) private var shop
    @State private var status: String?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            List {
                if shop.cart.isEmpty {
                    Text("Your cart is empty.")
                }
                ForEach(shop.cart.keys.sorted { $0.id < $1.id }) { product in
                    HStack {
                        Text("\(shop.cart[product] ?? 0) × \(product.name)")
                        Spacer()
                        Text(price(product.price * Double(shop.cart[product] ?? 0)))
                    }
                    .swipeActions { Button("Remove", role: .destructive) { shop.remove(product) } }
                }
                if !shop.cart.isEmpty {
                    Section {
                        Text("Total \(price(shop.cartTotal))").font(.headline)
                        Button("Check out") {
                            busy = true
                            Task {
                                let order = await shop.checkout()
                                status = order.map { "Order \($0.orderId) placed." } ?? "Checkout failed. Try again later."
                                busy = false
                            }
                        }
                        .disabled(busy)
                        .accessibilityIdentifier("checkout")
                    }
                }
                if let status {
                    Text(status).accessibilityIdentifier("checkout-status")
                }
            }
            .navigationTitle("Cart")
        }
    }
}

struct AccountView: View {
    @Environment(Shop.self) private var shop
    @State private var username = ""

    var body: some View {
        NavigationStack {
            Form {
                if let user = shop.user {
                    Text("Signed in as \(user)")
                    Button("Sign out") { shop.signOut() }.accessibilityIdentifier("sign-out")
                } else {
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("username")
                    Button("Sign in") { shop.signIn(username.trimmingCharacters(in: .whitespaces)) }
                        .disabled(username.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("sign-in")
                }
            }
            .navigationTitle("Account")
        }
    }
}
