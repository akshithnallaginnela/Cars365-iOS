import Combine
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SellFlowScreen: View {
    @ObservedObject var auth: AuthStore
    var initialRegistration = ""
    @StateObject private var store = SellDraftStore()
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var showingSignIn = false
    @State private var selectingFiles = false
    @State private var showingCamera = false
    @State private var showingLibrary = false
    @State private var discarding = false
    @State private var selectedAngle = "FRONT"
    @State private var requestId: String?
    @State private var importing = false
    private let angles = ["FRONT", "BACK", "LEFT_SIDE", "RIGHT_SIDE", "INTERIOR", "DAMAGES", "RC_FRONT", "RC_BACK", "ENGINE_VIDEO"]
    private var busy: Bool { store.busy || importing }
    private var titles: [String] { [AndroidCopy.text("owner_details"), AndroidCopy.text("vehicle_details"), "Photos & Video"] }
    var body: some View {
        VStack(spacing: 0) {
            AndroidHeader(title: requestId == nil ? titles[step] : AndroidCopy.text("sell_submitted_title"))
            if requestId == nil {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(0..<3) { index in
                        VStack(spacing: 6) {
                            Text(String(index + 1)).font(Cars365Style.font(13, .semibold)).foregroundStyle(index <= step ? .white : Cars365Style.secondary)
                                .frame(width: 30, height: 30).background(index <= step ? Cars365Style.green : Cars365Style.border, in: Circle())
                            Text(titles[index]).font(Cars365Style.font(11, index == step ? .bold : .regular)).multilineTextAlignment(.center)
                        }.frame(maxWidth: .infinity)
                    }
                }.padding(.horizontal, 20).padding(.vertical, 16)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if auth.session == nil {
                        Text("Sign in to save your vehicle details and send a sell request.")
                        Button("Sign in") { showingSignIn = true }.buttonStyle(BrandButtonStyle())
                    } else if let requestId {
                        VStack(spacing: 18) {
                            MaterialIcon(name: "check_circle", size: 72).foregroundStyle(Cars365Style.green)
                            AndroidLabel(key: "sell_review_pending_title", size: 22, weight: .bold)
                            AndroidLabel(key: "sell_review_pending_detail", size: 14).foregroundStyle(Cars365Style.secondary)
                            Text(requestId).font(Cars365Style.font(12)).textSelection(.enabled)
                            Button("Done") { dismiss() }.buttonStyle(BrandButtonStyle())
                        }.multilineTextAlignment(.center).padding(.vertical, 30)
                    } else {
                        if step == 0 { ownerFields }
                        else if step == 1 { vehicleFields }
                        else { mediaFields }
                        if let message = store.message { Text(message).font(Cars365Style.font(13)).foregroundStyle(.red) }
                        if !store.progress.isEmpty { ProgressView(store.progress).frame(maxWidth: .infinity) }
                        Text("Your draft is saved on this device. You can return and finish later.").font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary)
                        Button("Discard saved draft", role: .destructive) { discarding = true }.font(Cars365Style.font(13)).disabled(busy)
                    }
                }.padding(20)
            }
        }.background(Cars365Style.surface).toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if auth.session != nil && requestId == nil {
                    HStack(spacing: 12) {
                        if step > 0 { Button("Back") { step -= 1 }.buttonStyle(BrandButtonStyle(outlined: true)).disabled(busy) }
                        Button {
                            if step < 2 { step += 1 }
                            else { Task { requestId = await store.submit(auth: auth) } }
                        } label: {
                            HStack { Text(step < 2 ? "Continue" : "Submit request"); if busy { ProgressView().tint(.white) } }
                        }.buttonStyle(BrandButtonStyle())
                            .disabled(busy || (step == 0 && (store.draft.ownerName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || store.draft.registrationNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)) || (step > 0 && !store.valid))
                    }.padding(16).background(Color.white)
                }
            }
            .sheet(isPresented: $showingSignIn) { SignInScreen(auth: auth) { showingSignIn = false } }
            .sheet(isPresented: $showingCamera) { VehicleCamera(video: selectedAngle == "ENGINE_VIDEO") { importMedia($0) }.ignoresSafeArea() }
            .sheet(isPresented: $showingLibrary) {
                VehicleLibrary(video: selectedAngle == "ENGINE_VIDEO", onPick: importMedia, onError: { store.message = $0 })
            }
            .fileImporter(isPresented: $selectingFiles, allowedContentTypes: selectedAngle == "ENGINE_VIDEO" ? [.movie] : [.image]) { result in
                switch result {
                case .success(let url): importMedia(url)
                case .failure(let error): store.message = error.localizedDescription
                }
            }
            .confirmationDialog("Discard this saved draft and its photos?", isPresented: $discarding) {
                Button("Discard draft", role: .destructive) { store.discard(); step = 0 }
            }
            .onReceive(store.$draft.debounce(for: .milliseconds(400), scheduler: RunLoop.main)) { _ in store.save() }
            .task(id: auth.customer?.id) {
                store.load(customer: auth.customer)
                if store.draft.registrationNumber.isEmpty { store.draft.registrationNumber = initialRegistration }
                requestId = nil
            }
    }
    private var ownerFields: some View {
        VStack(alignment: .leading, spacing: 16) {
            AndroidLabel(key: "owner_details_subtitle", size: 14).foregroundStyle(Cars365Style.secondary)
            AndroidCard {
                VStack(alignment: .leading, spacing: 12) {
                    AndroidLabel(key: "full_name_label", size: 14, weight: .semibold)
                    TextField("Full name", text: $store.draft.ownerName).textContentType(.name).textFieldStyle(BrandFieldStyle())
                    AndroidLabel(key: "rc_number", size: 14, weight: .semibold)
                    TextField(AndroidCopy.text("enter_rc_number"), text: $store.draft.registrationNumber).textInputAutocapitalization(.characters).textFieldStyle(BrandFieldStyle())
                    AndroidLabel(key: "rc_number_example", size: 12).foregroundStyle(Cars365Style.secondary)
                }
            }.disabled(busy)
        }
    }
    private var vehicleFields: some View {
        VStack(alignment: .leading, spacing: 16) {
            AndroidLabel(key: "vehicle_details_subtitle", size: 14).foregroundStyle(Cars365Style.secondary)
            AndroidCard {
                VStack(alignment: .leading, spacing: 12) {
                    field("Brand", text: $store.draft.brand)
                    field("Model", text: $store.draft.model)
                    field("Variant (optional)", text: $store.draft.variant)
                    field("Year", text: $store.draft.year, keyboard: .numberPad)
                    field("Kilometres driven (optional)", text: $store.draft.kmDriven, keyboard: .numberPad)
                    field("Seats (optional)", text: $store.draft.seating, keyboard: .numberPad)
                    Picker("Fuel", selection: $store.draft.fuelType) {
                        Text("Choose fuel (optional)").tag("")
                        ForEach(["Petrol", "Diesel", "CNG", "Electric", "Hybrid"], id: \.self) { Text($0).tag($0) }
                    }.frame(minHeight: 48)
                    Picker("Transmission", selection: $store.draft.transmission) {
                        Text("Choose transmission (optional)").tag("")
                        ForEach(["Manual", "Automatic"], id: \.self) { Text($0).tag($0) }
                    }.frame(minHeight: 48)
                    field(AndroidCopy.text("car_location_city"), text: $store.draft.city)
                }
            }.disabled(busy)
        }
    }
    private var mediaFields: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Photos & Video (Optional)").font(Cars365Style.font(20, .bold))
            Text("Add clear photos of your car and its RC. Engine video: MP4, up to 90 seconds and 20 MB. Photos: up to 10 MB each.").font(Cars365Style.font(13)).foregroundStyle(Cars365Style.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(angles, id: \.self) { angle in
                    VStack(spacing: 8) {
                        if let media = store.draft.media.first(where: { $0.angle == angle }), let url = store.previewURL(for: media), media.mime != "video/mp4", let image = UIImage(contentsOfFile: url.path) {
                            Image(uiImage: image).resizable().scaledToFill().frame(height: 92).clipped()
                        } else {
                            Image(systemName: angle == "ENGINE_VIDEO" ? "video" : "camera").font(.system(size: 28)).foregroundStyle(Cars365Style.green).frame(height: 92)
                        }
                        Text(angleTitle(angle)).font(Cars365Style.font(12, .semibold))
                        Menu {
                            if UIImagePickerController.isSourceTypeAvailable(.camera) { Button("Use camera") { selectedAngle = angle; showingCamera = true } }
                            Button("Photo library") { selectedAngle = angle; showingLibrary = true }
                            Button("Choose from files") { selectedAngle = angle; selectingFiles = true }
                            if store.draft.media.contains(where: { $0.angle == angle }) { Button("Remove", role: .destructive) { store.remove(angle: angle) } }
                        } label: {
                            Text(store.draft.media.contains(where: { $0.angle == angle }) ? "Change / remove" : "Add").font(Cars365Style.font(12, .semibold)).frame(minHeight: 36)
                        }
                    }.frame(maxWidth: .infinity).padding(8).background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Cars365Style.border)).disabled(busy)
                }
            }
        }
    }
    private func field(_ title: String, text: Binding<String>, keyboard: UIKeyboardType = .default, capitalized: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Cars365Style.font(14, .semibold))
            TextField(title, text: text).keyboardType(keyboard).textInputAutocapitalization(capitalized ? .characters : .words).textFieldStyle(BrandFieldStyle())
        }
    }
    private func angleTitle(_ value: String) -> String { value.replacingOccurrences(of: "_", with: " ").capitalized }
    private func importMedia(_ url: URL) {
        let angle = selectedAngle
        importing = true
        Task {
            await store.add(url, angle: angle)
            if url.path.hasPrefix(FileManager.default.temporaryDirectory.path) { try? FileManager.default.removeItem(at: url) }
            importing = false
        }
    }
}
