import Foundation

/// Retry interrupted reads without replaying writes such as payment creation.
enum HTTPTransport {
    static func data(for request: URLRequest, session: URLSession = Cars365URLSession.shared) async throws -> (Data, URLResponse) {
        let canRetry = (request.httpMethod ?? "GET") == "GET"
        for attempt in 0...2 {
            try Task.checkCancellation()
            do {
                let result = try await session.data(for: request)
                if canRetry, attempt < 2, let http = result.1 as? HTTPURLResponse,
                   [408, 500, 502, 503, 504].contains(http.statusCode) {
                    try await pause(attempt: attempt)
                    continue
                }
                return result
            } catch let error as URLError {
                if error.code == .cancelled { throw CancellationError() }
                guard canRetry, attempt < 2,
                      [.timedOut, .networkConnectionLost, .cannotConnectToHost,
                       .cannotFindHost, .dnsLookupFailed].contains(error.code) else { throw error }
                try await pause(attempt: attempt)
            }
        }
        throw URLError(.cannotLoadFromNetwork)
    }

    private static func pause(attempt: Int) async throws {
        try await Task.sleep(nanoseconds: UInt64(attempt + 1) * 350_000_000)
    }
}
