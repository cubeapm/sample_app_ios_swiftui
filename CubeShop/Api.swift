import Foundation

struct Product: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let price: Double
    let description: String
}

struct Order: Codable, Sendable {
    let orderId: String
    let amount: Double
}

/// The backend answered with a non-2xx status.
struct ApiError: LocalizedError {
    let status: Int
    let message: String
    var errorDescription: String? { "HTTP \(status): \(message)" }
}

/// Talks to the sample backend (see backend/ and BACKEND_URL in Config/).
enum Api {
    static let baseURL: URL = {
        let value = Bundle.main.object(forInfoDictionaryKey: "BackendURL") as? String ?? ""
        return URL(string: value) ?? URL(string: "http://localhost:8000")!
    }()

    // A short timeout so the "timeout" scenario fails quickly.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 5
        return URLSession(configuration: configuration)
    }()

    static func products() async throws -> [Product] {
        try JSONDecoder().decode([Product].self, from: await get(path: "/products"))
    }

    static func product(id: Int) async throws -> Product {
        try JSONDecoder().decode(Product.self, from: await get(path: "/products/\(id)"))
    }

    static func checkout(_ cart: [Product: Int]) async throws -> Order {
        struct Item: Encodable { let productId: Int; let quantity: Int }
        struct Body: Encodable { let items: [Item] }
        let body = Body(items: cart.map { Item(productId: $0.key.id, quantity: $0.value) })

        var request = URLRequest(url: baseURL.appending(path: "checkout"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return try JSONDecoder().decode(Order.self, from: await send(request))
    }

    /// GET a path on the backend, e.g. "/status/500".
    static func get(path: String) async throws -> Data {
        try await get(url: URL(string: path, relativeTo: baseURL)!)
    }

    /// GET any URL.
    static func get(url: URL) async throws -> Data {
        try await send(URLRequest(url: url))
    }

    private static func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            struct ErrorBody: Decodable { let error: String }
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                ?? String(decoding: data, as: UTF8.self)
            throw ApiError(status: http.statusCode, message: message)
        }
        return data
    }
}
