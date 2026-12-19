import Foundation
import ImageIO
import UniformTypeIdentifiers
import UserNotifications

final class NotificationService: UNNotificationServiceExtension, URLSessionDataDelegate {
    private static let maximumImageBytes = 5 * 1024 * 1024
    private static let imageHost = "images.cars365.co"

    private let lock = NSLock()
    private var contentHandler: ((UNNotificationContent) -> Void)?
    private var bestAttemptContent: UNMutableNotificationContent?
    private var imageResponse: HTTPURLResponse?
    private var imageData = Data()
    private var session: URLSession?
    private var downloadTask: URLSessionDataTask?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        lock.lock()
        self.contentHandler = contentHandler
        let content = request.content.mutableCopy() as? UNMutableNotificationContent
        bestAttemptContent = content
        lock.unlock()

        guard let content,
              let rawURL = request.content.userInfo["imageUrl"] as? String,
              let url = Self.trustedImageURL(rawURL) else {
            complete()
            return
        }

        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 12
        session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)

        var imageRequest = URLRequest(url: url)
        imageRequest.setValue("image/jpeg,image/png,image/heic,image/webp", forHTTPHeaderField: "Accept")
        downloadTask = session?.dataTask(with: imageRequest)
        downloadTask?.resume()
    }

    override func serviceExtensionTimeWillExpire() {
        downloadTask?.cancel()
        session?.invalidateAndCancel()
        complete()
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        guard let destination = request.url,
              Self.trustedImageURL(destination.absoluteString) != nil else {
            completionHandler(nil)
            complete()
            return
        }
        completionHandler(request)
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let mimeType = http.mimeType?.lowercased(),
              ["image/jpeg", "image/png", "image/heic", "image/heif", "image/webp"].contains(mimeType),
              http.expectedContentLength < 0 || http.expectedContentLength <= Int64(Self.maximumImageBytes) else {
            completionHandler(.cancel)
            complete()
            return
        }

        lock.lock()
        imageResponse = http
        lock.unlock()
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        lock.lock()
        let withinLimit = imageData.count + data.count <= Self.maximumImageBytes
        if withinLimit { imageData.append(data) }
        lock.unlock()

        if !withinLimit {
            dataTask.cancel()
            complete()
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        lock.lock()
        let response = imageResponse
        let data = imageData
        lock.unlock()

        guard error == nil, let response, (200..<300).contains(response.statusCode),
              let attachment = makeAttachment(from: data) else {
            complete()
            return
        }

        lock.lock()
        if contentHandler != nil { bestAttemptContent?.attachments = [attachment] }
        lock.unlock()
        complete()
    }

    private func complete() {
        lock.lock()
        let handler = contentHandler
        contentHandler = nil
        let content = bestAttemptContent
        bestAttemptContent = nil
        lock.unlock()

        guard let handler, let content else { return }
        session?.finishTasksAndInvalidate()
        handler(content)
    }

    private static func trustedImageURL(_ raw: String) -> URL? {
        guard raw.count <= 500, let components = URLComponents(string: raw),
              components.scheme?.lowercased() == "https",
              components.host?.lowercased() == imageHost,
              components.user == nil, components.password == nil, components.port == nil,
              components.query == nil, components.fragment == nil,
              !components.path.isEmpty else { return nil }
        return components.url
    }

    private func makeAttachment(from data: Data) -> UNNotificationAttachment? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1200
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }

        let jpeg = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(jpeg, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("jpg")
        do {
            try jpeg.write(to: fileURL, options: .atomic)
            return try UNNotificationAttachment(
                identifier: "cars365-car-image",
                url: fileURL,
                options: [UNNotificationAttachmentOptionsTypeHintKey: UTType.jpeg.identifier]
            )
        } catch {
            try? FileManager.default.removeItem(at: fileURL)
            return nil
        }
    }
}
