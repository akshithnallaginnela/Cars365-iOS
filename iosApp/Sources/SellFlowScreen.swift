import SwiftUI
import UIKit
import UniformTypeIdentifiers
import PhotosUI

struct VehicleLibrary: UIViewControllerRepresentable {
    let video: Bool
    let onPick: (URL) -> Void
    let onError: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.selectionLimit = 1
        configuration.filter = video ? .videos : .images
        configuration.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: PHPickerViewController, context: Context) { }
    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: VehicleLibrary
        init(_ parent: VehicleLibrary) { self.parent = parent }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider else { parent.dismiss(); return }
            let contentType = parent.video ? UTType.movie.identifier : UTType.image.identifier
            provider.loadFileRepresentation(forTypeIdentifier: contentType) { [parent] source, error in
                do {
                    guard let source else { throw error ?? CocoaError(.fileReadUnknown) }
                    let suffix = source.pathExtension.isEmpty ? (parent.video ? "mov" : "jpg") : source.pathExtension
                    let target = FileManager.default.temporaryDirectory.appendingPathComponent("sell-library-" + UUID().uuidString + "." + suffix)
                    try FileManager.default.copyItem(at: source, to: target)
                    try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: target.path)
                    DispatchQueue.main.async { parent.dismiss(); parent.onPick(target) }
                } catch {
                    DispatchQueue.main.async { parent.dismiss(); parent.onError("The selected media could not be imported. Try another item or choose it from Files.") }
                }
            }
        }
    }
}

struct VehicleCamera: UIViewControllerRepresentable {
    let video: Bool
    let onCapture: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.mediaTypes = [video ? UTType.movie.identifier : UTType.image.identifier]
        picker.videoMaximumDuration = 90
        picker.videoQuality = .typeMedium
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) { }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: VehicleCamera
        init(_ parent: VehicleCamera) { self.parent = parent }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let url = info[.mediaURL] as? URL { parent.onCapture(url) }
            else if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.85) {
                let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
                do { try data.write(to: url, options: .completeFileProtection); parent.onCapture(url) }
                catch { return }
            }
            parent.dismiss()
        }
    }
}
