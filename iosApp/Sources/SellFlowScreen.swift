import Combine
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SellFlowScreen: View {
    @ObservedObject var auth: AuthStore
    @StateObject private var store = SellDraftStore()
    @State private var showingSignIn = false
    @State private var selectingFiles = false
    @State private var showingCamera = false
    @State private var discarding = false
    @State private var selectedAngle = "FRONT"
    @State private var requestId: String?
    @State private var importing = false
    @State private var history: [RequestStatus] = []
    private let angles = ["FRONT", "BACK", "LEFT_SIDE", "RIGHT_SIDE", "INTERIOR", "DAMAGES", "RC_FRONT", "RC_BACK", "ENGINE_VIDEO"]
    private var busy: Bool { store.busy || importing }

    var body: some View {
        Form {
            if auth.session == nil {
                Section {
                    Text("Sign in to save your vehicle details and send a sell request.")
                    Button("Sign in") { showingSignIn = true }
                }
            } else if let requestId {
                Section {
                    Label("Sell request sent", systemImage: "checkmark.circle.fill")
                    Text("Reference: \(requestId)").textSelection(.enabled)
                    Text("Your request is saved. CARS 365 will contact you about the next steps.")
                    Button("Done") { self.requestId = nil }
                }
            } else {
                Section {
                    Text("Your draft and selected media are saved on this device. You can return and finish later.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Owner") {
                    TextField("Full name", text: $store.draft.ownerName).textContentType(.name)
                    TextField("City", text: $store.draft.city).textContentType(.addressCity)
                }
                Section("Vehicle") {
                    TextField("Registration number", text: $store.draft.registrationNumber).textInputAutocapitalization(.characters)
                    TextField("Brand", text: $store.draft.brand)
                    TextField("Model", text: $store.draft.model)
                    TextField("Variant (optional)", text: $store.draft.variant)
                    TextField("Year", text: $store.draft.year).keyboardType(.numberPad)
                    TextField("Kilometres driven (optional)", text: $store.draft.kmDriven).keyboardType(.numberPad)
                    TextField("Expected price in rupees (optional)", text: $store.draft.expectedPrice).keyboardType(.numberPad)
                    TextField("Number of owners (optional)", text: $store.draft.ownershipCount).keyboardType(.numberPad)
                    TextField("Seats (optional)", text: $store.draft.seating).keyboardType(.numberPad)
                    Picker("Fuel", selection: $store.draft.fuelType) {
                        Text("Choose (optional)").tag("")
                        ForEach(["Petrol", "Diesel", "CNG", "Electric", "Hybrid", "LPG"], id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Transmission", selection: $store.draft.transmission) {
                        Text("Choose (optional)").tag("")
                        ForEach(["Manual", "Automatic", "AMT", "CVT", "DCT"], id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Body type (optional)", text: $store.draft.bodyType)
                    TextField("Preferred inspection time (optional)", text: $store.draft.inspectionSlot)
                }
                Section("Photos and engine video (optional)") {
                    Picker("View", selection: $selectedAngle) {
                        ForEach(angles, id: \.self) { Text(angleTitle($0)).tag($0) }
                    }
                    Button { selectingFiles = true } label: { Label("Choose from library or files", systemImage: "photo.on.rectangle") }
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button { showingCamera = true } label: { Label("Use camera", systemImage: "camera") }
                    }
                    Text("Photos: up to 10 MB. Engine video: MP4, up to 20 MB and 90 seconds.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(store.draft.media) { item in
                        HStack {
                            Label(angleTitle(item.angle), systemImage: item.mime == "video/mp4" ? "video" : "photo")
                            Spacer()
                            Button(role: .destructive) { store.remove(angle: item.angle) } label: {
                                Image(systemName: "trash").accessibilityLabel("Remove \(angleTitle(item.angle))")
                            }.buttonStyle(.borderless)
                        }
                    }
                }
                if let message = store.message { Section { Text(message).foregroundStyle(.red) } }
                Section {
                    Button {
                        Task {
                            requestId = await store.submit(auth: auth)
                            await loadHistory()
                        }
                    } label: {
                        HStack {
                            if busy { ProgressView() }
                            Text(store.progress.isEmpty ? "Send sell request" : store.progress)
                        }
                    }.disabled(!store.valid || busy)
                    Button("Discard saved draft", role: .destructive) { discarding = true }
                }
            }
            if !history.isEmpty {
                Section("Your sell requests") { ForEach(history) { RequestStatusRow(request: $0) } }
            }
        }
        .disabled(busy)
        .navigationTitle("Sell")
        .sheet(isPresented: $showingSignIn) { SignInScreen(auth: auth) { showingSignIn = false } }
        .sheet(isPresented: $showingCamera) {
            VehicleCamera(video: selectedAngle == "ENGINE_VIDEO") { url in importMedia(url) }.ignoresSafeArea()
        }
        .fileImporter(isPresented: $selectingFiles,
            allowedContentTypes: selectedAngle == "ENGINE_VIDEO" ? [.movie] : [.image]) { result in
            switch result {
            case .success(let url): importMedia(url)
            case .failure(let error): store.message = error.localizedDescription
            }
        }
        .confirmationDialog("Discard this saved draft and its photos?", isPresented: $discarding) {
            Button("Discard draft", role: .destructive) { store.discard() }
        }
        .onReceive(store.$draft.debounce(for: .milliseconds(400), scheduler: RunLoop.main)) { _ in store.save() }
        .task(id: auth.customer?.id) {
            store.load(customer: auth.customer)
            history = []
            requestId = nil
            await loadHistory()
        }
    }
    private func angleTitle(_ value: String) -> String { value.replacingOccurrences(of: "_", with: " ").capitalized }
    private func importMedia(_ url: URL) {
        let angle = selectedAngle
        importing = true
        Task { await store.add(url, angle: angle); importing = false }
    }
    private func loadHistory() async {
        guard auth.session != nil else { return }
        do { history = try await auth.sellHistory() }
        catch { store.message = error.localizedDescription }
    }
}

private struct VehicleCamera: UIViewControllerRepresentable {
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

