import Foundation

/// Keeps authenticated API requests and public image reads on their original HTTPS host.
enum Cars365URLSession {
    private static let redirectPolicy = SameHostRedirectPolicy()
    static let shared: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        return URLSession(configuration: configuration, delegate: redirectPolicy, delegateQueue: nil)
    }()
}

private final class SameHostRedirectPolicy: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        guard let source = task.currentRequest?.url, let destination = request.url,
              source.scheme?.lowercased() == "https", destination.scheme?.lowercased() == "https",
              source.host?.lowercased() == destination.host?.lowercased(),
              source.port == destination.port,
              destination.user == nil, destination.password == nil else {
            completionHandler(nil)
            return
        }
        completionHandler(request)
    }
}
