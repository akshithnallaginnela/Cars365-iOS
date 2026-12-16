import Foundation
import ImageIO
import UniformTypeIdentifiers
import UserNotifications

final class NotificationService: UNNotificationServiceExtension {
    private let lock = NSLock()
    private var contentHandler: ((UNNotificationContent) -> Void)?
    private var bestAttemptContent: UNMutableNotificationContent?
    private var downloadTask: URLSessionDataTask?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        lock.lock()
        self.contentHandler = contentHandler
        lock.unlock()

        guard let content = request.content.mutableCopy() as? UNMutableNotificationContent else {
            complete(request.content)
            return
        }
        bestAttemptContent = content

        guard let rawURL = request.content.userInfo["imageUrl"] as? String,
              let url = URL(string: rawURL),
              url.scheme?.lowercased() == "https",
              url.host != nil else {
            complete(content)
            return
        }

        var imageRequest = URLRequest(url: url)
        imageRequest.timeoutInterval = 8
        downloadTask = URLSession.shared.dataTask(with: imageRequest) { [weak self] data, response, error in
            guard let self else { return }
            defer { self.complete(content) }

            guard error == nil,
                  let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode),
                  let data, data.count <= 5 * 1024 * 1024,
                  let attachment = self.makeAttachment(from: data) else { return }
            content.attachments = [attachment]
        }
        downloadTask?.resume()
    }

    override func serviceExtensionTimeWillExpire() {
        downloadTask?.cancel()
        complete()
    }

    private func complete(_ content: UNNotificationContent? = nil) {
        lock.lock()
        let handler = contentHandler
        contentHandler = nil
        let fallback = bestAttemptContent
        lock.unlock()

        guard let handler, let content = content ?? fallback else { return }
        handler(content)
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
