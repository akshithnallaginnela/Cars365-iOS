import Combine
import Foundation
import UIKit
import AVFoundation

struct SellMediaDraft: Codable, Identifiable {
    var id = UUID().uuidString
    let angle: String
    let fileName: String
    let mime: String
    let size: Int
    var attemptKey = UUID().uuidString
    var attemptStartedAt: Date?
    var uploaded = false
}

struct SellDraft: Codable {
    var clientSubmissionId = UUID().uuidString
    var serverId: String?
    var ownerName = ""
    var registrationNumber = ""
    var brand = ""
    var model = ""
    var variant = ""
    var year = ""
    var city = ""
    var fuelType = ""
    var transmission = ""
    var kmDriven = ""
    var seating = ""
    var media: [SellMediaDraft] = []
}

@MainActor
final class SellDraftStore: ObservableObject {
    @Published var draft = SellDraft()
    @Published var message: String?
    @Published var busy = false
    @Published var progress = ""
    private var directory: URL?
    private var accountId: String?

    func load(customer: Customer?) {
        guard !busy else { return }
        guard accountId != customer?.id || directory == nil else { return }
        accountId = customer?.id
        draft = SellDraft()
        directory = nil
        message = nil
        guard let id = customer?.id, UUID(uuidString: id) != nil,
              let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
        let folder = root.appendingPathComponent("SellDrafts/\(id)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
            directory = folder
            let file = folder.appendingPathComponent("draft.json")
            if FileManager.default.fileExists(atPath: file.path) {
                draft = try JSONDecoder().decode(SellDraft.self, from: Data(contentsOf: file))
            } else {
                draft.ownerName = customer?.name ?? ""
                draft.city = customer?.city ?? ""
            }
        } catch { message = "Your saved draft could not be opened. Please try again before changing it." }
    }

    func previewURL(for media: SellMediaDraft) -> URL? {
        guard let directory, media.fileName == (media.fileName as NSString).lastPathComponent else { return nil }
        return directory.appendingPathComponent(media.fileName)
    }

    func save() {
        guard let directory else { return }
        do {
            try JSONEncoder().encode(draft).write(to: directory.appendingPathComponent("draft.json"),
                options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch { message = "Your draft could not be saved on this device. Please free storage and try again." }
    }

    func add(_ url: URL, angle: String) async {
        guard let directory else { return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let video = angle == "ENGINE_VIDEO"
            let id = UUID().uuidString
            let destination = directory.appendingPathComponent(id + (video ? ".mp4" : ".jpg"))
            if video {
                let asset = AVURLAsset(url: url)
                let duration = try await asset.load(.duration).seconds
                guard duration.isFinite, duration > 0, duration <= 90 else {
                    throw AuthError.server("Choose an engine video that is 90 seconds or shorter.")
                }
                guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetMediumQuality) else {
                    throw AuthError.server("This video cannot be converted. Choose another clip.")
                }
                exporter.outputURL = destination
                exporter.outputFileType = .mp4
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    exporter.exportAsynchronously { continuation.resume() }
                }
                guard exporter.status == .completed else { throw AuthError.server("The video could not be prepared. Please try again.") }
            } else {
                let source = try Data(contentsOf: url, options: .mappedIfSafe)
                guard source.count <= 30 * 1024 * 1024, let image = UIImage(data: source) else {
                    throw AuthError.server("Choose a valid vehicle photo under 30 MB.")
                }
                let scale = min(1, 2400 / max(image.size.width, image.size.height))
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                let rendered = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
                guard let jpeg = rendered.jpegData(compressionQuality: 0.85) else { throw AuthError.invalidResponse }
                try jpeg.write(to: destination, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
            let size = try destination.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size > 0, size <= (video ? 20 : 10) * 1024 * 1024 else {
                try? FileManager.default.removeItem(at: destination)
                throw AuthError.server("Photos must be under 10 MB and engine videos under 20 MB.")
            }
            guard self.directory == directory else {
                try? FileManager.default.removeItem(at: destination)
                return
            }
            remove(angle: angle)
            draft.media.append(SellMediaDraft(angle: angle, fileName: destination.lastPathComponent,
                mime: video ? "video/mp4" : "image/jpeg", size: size))
            save()
            message = nil
        } catch { message = error.localizedDescription }
    }

    func remove(angle: String) {
        guard let directory else { return }
        for item in draft.media where item.angle == angle {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(item.fileName))
        }
        draft.media.removeAll { $0.angle == angle }
        save()
    }

    func discard() {
        for angle in draft.media.map(\.angle) { remove(angle: angle) }
        draft = SellDraft()
        save()
    }

    var valid: Bool {
        guard let year = Int(draft.year) else { return false }
        return draft.ownerName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
            && !draft.brand.isEmpty && !draft.model.isEmpty && !draft.city.isEmpty
            && draft.registrationNumber.count >= 6
            && (1980...(Calendar.current.component(.year, from: Date()) + 1)).contains(year)
    }

    func submit(auth: AuthStore) async -> String? {
        guard valid, !busy, let directory, auth.customer?.id == accountId else { return nil }
        busy = true
        defer {
            busy = false
            progress = ""
            if auth.customer?.id != accountId { load(customer: auth.customer) }
        }
        message = nil
        do {
            progress = "Saving vehicle details…"
            var fields: [String: Any] = ["ownerName": draft.ownerName, "rcNumber": draft.registrationNumber,
                "registrationNumber": draft.registrationNumber.uppercased(), "brand": draft.brand,
                "model": draft.model, "year": Int(draft.year)!, "city": draft.city]
            for (key, value) in ["variant": draft.variant, "fuelType": draft.fuelType,
                "transmission": draft.transmission] where !value.isEmpty {
                fields[key] = value
            }
            for (key, value) in ["kmDriven": draft.kmDriven, "seating": draft.seating] where !value.isEmpty {
                guard let number = Int(value), number >= 0 else { throw AuthError.server("Enter a valid number for \(key).") }
                fields[key] = number
            }
            fields["clientSubmissionId"] = draft.clientSubmissionId
            let receipt: SellDraftReceipt = try await auth.apiRequest("api/v1/sell-submissions", method: "POST", body: MobileAPI.body(fields))
            guard auth.customer?.id == accountId else { throw AuthError.unauthorized }
            draft.serverId = receipt.id
            save()
            if receipt.status != "draft" { discard(); return receipt.id }
            for index in draft.media.indices {
                guard auth.customer?.id == accountId else { throw AuthError.unauthorized }
                if draft.media[index].uploaded { continue }
                progress = "Uploading \(index + 1) of \(draft.media.count)…"
                if let started = draft.media[index].attemptStartedAt, Date().timeIntervalSince(started) > 290 {
                    draft.media[index].attemptKey = UUID().uuidString
                }
                let item = draft.media[index]
                let path = "api/v1/sell-submissions/\(receipt.id)/media"
                let prepared: SellMediaReceipt = try await auth.apiRequest(path, method: "POST", body: MobileAPI.body([
                    "operation": "initiate", "attemptKey": item.attemptKey, "angle": item.angle,
                    "mime": item.mime, "sizeBytes": item.size]))
                guard auth.customer?.id == accountId else { throw AuthError.unauthorized }
                if prepared.status != "finalized" {
                    guard let capability = prepared.capability else { throw AuthError.invalidResponse }
                    draft.media[index].attemptStartedAt = Date()
                    save()
                    let data = try Data(contentsOf: directory.appendingPathComponent(item.fileName))
                    guard data.count == item.size else { throw AuthError.server("A saved photo or video is missing. Please add it again.") }
                    let _: SellMediaReceipt = try await auth.apiRequest(path, method: "PUT", body: data,
                        contentType: item.mime, headers: ["X-Upload-Capability": capability])
                    let finalized: SellMediaReceipt = try await auth.apiRequest(path, method: "POST", body: MobileAPI.body([
                        "operation": "finalize", "attemptKey": item.attemptKey]))
                    guard auth.customer?.id == accountId else { throw AuthError.unauthorized }
                    guard finalized.status == "finalized" else { throw AuthError.invalidResponse }
                }
                draft.media[index].uploaded = true
                save()
            }
            progress = "Submitting request…"
            let submitted: SellDraftReceipt = try await auth.apiRequest("api/v1/sell-submissions/\(receipt.id)/submit",
                method: "POST", body: MobileAPI.body(["source": "ios-sell"]))
            discard()
            return submitted.id
        } catch { message = error.localizedDescription; return nil }
    }
}

private struct SellDraftReceipt: Decodable { let id: String; let status: String }
private struct SellMediaReceipt: Decodable { let status: String; let capability: String? }
