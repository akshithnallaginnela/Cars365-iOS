import Foundation

enum MobileAPI {
    private struct Envelope<T: Decodable>: Decodable {
        let ok: Bool
        let data: T?
        let error: String?
    }
    struct Receipt: Decodable { let status: String? }

    static func request<T: Decodable>(_ path: String, method: String = "GET", body: Data? = nil,
        token: String? = nil, contentType: String = "application/json",
        headers: [String: String] = [:]) async throws -> T {
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path),
            cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = method
        request.httpBody = body
        request.timeoutInterval = method == "PUT" ? 120 : 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil { request.setValue(contentType, forHTTPHeaderField: "Content-Type") }
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        let (data, response) = try await HTTPTransport.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        if http.statusCode == 401 { throw AuthError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            let error = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            throw AuthError.server(error?["error"] as? String ?? "Could not complete the request. Please try again.")
        }
        let envelope = try JSONDecoder().decode(Envelope<T>.self, from: data)
        guard envelope.ok, let payload = envelope.data else { throw AuthError.invalidResponse }
        return payload
    }

    static func body(_ values: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: values, options: [.sortedKeys])
    }
}
