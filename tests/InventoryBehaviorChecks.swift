import Foundation

private final class FixtureProtocol: URLProtocol {
    struct Reply { var status = 200; var body: Data; var delay: TimeInterval = 0 }
    private static let lock = NSLock()
    private static var handler: (URLRequest, Int) -> Reply = { _, _ in fatalError("Missing fixture") }
    private static var count = 0
    private var work: DispatchWorkItem?

    static func reset(_ handler: @escaping (URLRequest, Int) -> Reply) {
        lock.lock(); defer { lock.unlock() }
        self.handler = handler
        count = 0
    }
    static var requestCount: Int { lock.lock(); defer { lock.unlock() }; return count }
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.lock.lock()
        Self.count += 1
        let reply = Self.handler(request, Self.count)
        Self.lock.unlock()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let response = HTTPURLResponse(url: self.request.url!, statusCode: reply.status,
                httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!
            self.client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            self.client?.urlProtocol(self, didLoad: reply.body)
            self.client?.urlProtocolDidFinishLoading(self)
        }
        self.work = work
        DispatchQueue.global().asyncAfter(deadline: .now() + reply.delay, execute: work)
    }
    override func stopLoading() { work?.cancel() }
}

@main
enum InventoryBehaviorChecks {
    private static func car(_ id: String = "a", status: String = "published", hasPhoto: Bool = false) -> [String: Any] {
        ["id": id, "name": "Fixture \(id)", "price": 450000, "status": status,
         "images": hasPhoto ? [["url": "https://images.example/old-car.jpg"]] : []]
    }
    private static func reply(_ data: [String: Any], delay: TimeInterval = 0) -> FixtureProtocol.Reply {
        FixtureProtocol.Reply(body: try! JSONSerialization.data(withJSONObject: ["ok": true, "data": data]), delay: delay)
    }
    private static func page(_ cars: [[String: Any]], cursor: String? = nil, delay: TimeInterval = 0) -> FixtureProtocol.Reply {
        var data: [String: Any] = ["cars": cars, "hasMore": cursor != nil]
        if let cursor { data["nextCursor"] = cursor }
        return reply(data, delay: delay)
    }
    @MainActor
    static func main() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        // Transient first-load errors recover without a manual Retry tap.
        FixtureProtocol.reset { request, count in
            assert(request.cachePolicy == .reloadIgnoringLocalCacheData)
            return count == 1 ? .init(status: 503, body: Data()) : page([car(status: "sold", hasPhoto: true)])
        }
        let inventory = InventoryStore(session: session, cacheDirectory: nil)
        await inventory.refresh()
        assert(FixtureProtocol.requestCount == 2 && inventory.errorMessage == nil)
        assert(inventory.cars.first?.isSold == true)
        assert(inventory.cars.first?.coverImage?.fullURL != nil)
        let oldListing = inventory.cars[0]

        // A fresh detail updates the same car shown in both inventory tabs,
        // including removing its old photo and sold badge.
        FixtureProtocol.reset { _, _ in reply(["car": car(status: "published")]) }
        _ = try await inventory.detail(for: inventory.cars[0])
        assert(inventory.cars[0].status == "published" && inventory.cars[0].coverImage == nil)
        assert(oldListing.id == inventory.cars[0].id && oldListing != inventory.cars[0],
            "SwiftUI must see content changes even when the car ID stays the same.")
        let image = try JSONDecoder().decode(CarImage.self,
            from: Data(#"{"url":"https://images.example/car.jpg","thumbnailUrl":" "}"#.utf8))
        assert(image.thumbnailURL == image.fullURL)
        let emptyImage = try JSONDecoder().decode(CarImage.self, from: Data(#"{"url":" "}"#.utf8))
        assert(emptyImage.fullURL == nil && emptyImage.thumbnailURL == nil)

        // Home disappearing does not cancel the request also used by Buy Cars.
        FixtureProtocol.reset { _, _ in page([car("shared")], delay: 0.1) }
        let firstView = Task { await inventory.refresh() }
        while FixtureProtocol.requestCount == 0 { await Task.yield() }
        let secondView = Task { await inventory.refresh() }
        firstView.cancel()
        await firstView.value
        await secondView.value
        assert(FixtureProtocol.requestCount == 1 && inventory.cars.first?.id == "shared")
        assert(inventory.errorMessage == nil && !inventory.isLoading)

        // Admin changes invalidate cursors; restart page one automatically.
        FixtureProtocol.reset { request, count in
            if request.url?.query?.contains("cursor=") == true {
                return .init(status: 409, body: Data(#"{"ok":false,"code":"REVISION_CHANGED"}"#.utf8))
            }
            return count == 1 ? page([car(status: "sold")], cursor: "old") : page([car(status: "published")])
        }
        await inventory.refresh()
        await inventory.loadNextPage()
        assert(FixtureProtocol.requestCount == 3 && inventory.cars[0].status == "published")
        assert(inventory.errorMessage == nil)

        // A slow old page cannot append cars after a newer refresh has replaced it.
        FixtureProtocol.reset { request, count in
            if request.url?.query?.contains("cursor=") == true { return page([car("stale")], delay: 0.2) }
            return count == 1 ? page([car("old")], cursor: "old") : page([car("fresh")])
        }
        await inventory.refresh()
        let oldPage = Task { await inventory.loadNextPage() }
        while FixtureProtocol.requestCount < 2 { await Task.yield() }
        await inventory.refresh()
        await oldPage.value
        assert(inventory.cars.map(\.id) == ["fresh"])

        // Retry policy must never replay order creation or another write.
        FixtureProtocol.reset { _, _ in .init(status: 503, body: Data()) }
        var payment = URLRequest(url: URL(string: "https://fixture.example/checkout")!)
        payment.httpMethod = "POST"
        let (_, response) = try await HTTPTransport.data(for: payment, session: session)
        assert((response as? HTTPURLResponse)?.statusCode == 503 && FixtureProtocol.requestCount == 1)
        print("Inventory checks passed: automatic retry, shared cancellation, fresh status/photos, cursor restart, page races and no payment replay.")
    }
}
