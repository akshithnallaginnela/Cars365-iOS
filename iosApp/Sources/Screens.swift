import Foundation
import SwiftUI
import AVKit

struct CarPhoto: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let url: URL?

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: reduceMotion ? nil : .easeOut(duration: 0.2))) { phase in
            switch phase {
            case .success(let image): image.resizable().scaledToFill()
            case .failure: placeholder
            case .empty: placeholder.overlay(ProgressView())
            @unknown default: placeholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private var placeholder: some View {
        Rectangle().fill(Color.gray.opacity(0.1))
            .overlay(Image(systemName: "car.side").font(.title2).foregroundStyle(.secondary))
    }
}

struct CarDetailScreen: View {
    private enum AccountAction { case save, enquire }
    let car: Car
    @ObservedObject var inventory: InventoryStore
    @ObservedObject var auth: AuthStore
    @State private var detail: Car?
    @State private var detailError: String?
    @State private var showingSignIn = false
    @State private var showingEnquiry = false
    @State private var pendingAction: AccountAction?
    @State private var videoPlayer: AVPlayer?

    private var shownCar: Car { detail ?? car }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                let photos = shownCar.images.compactMap(\.fullURL)
                if photos.isEmpty {
                    CarPhoto(url: nil).frame(height: 250)
                } else {
                    TabView {
                        ForEach(photos, id: \.self) { photo in
                            CarPhoto(url: photo).frame(height: 250)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .automatic))
                    .frame(height: 250)
                }
                VStack(alignment: .leading, spacing: 14) {
                    if shownCar.isSold {
                        Text("Sold").font(.subheadline.bold()).foregroundStyle(.secondary)
                    }
                    Text(shownCar.name)
                        .font(.largeTitle.bold())
                        .foregroundStyle(Cars365Style.ink)
                    Text(shownCar.priceText)
                        .font(.title2.bold())
                        .foregroundStyle(Cars365Style.green)
                    if let detailError {
                        Text(detailError).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let error = auth.errorMessage {
                        Text(error).font(.footnote).foregroundStyle(.red)
                    }
                    Divider()
                    Text("Overview").font(.title3.bold())
                    DetailLine(label: "Year", value: shownCar.year.map { String($0) })
                    DetailLine(label: "Kilometres", value: shownCar.mileageText)
                    DetailLine(label: "Fuel", value: shownCar.fuelType)
                    DetailLine(label: "Transmission", value: shownCar.transmission)
                    DetailLine(label: "Ownership", value: shownCar.ownership)
                    DetailLine(label: "Body", value: shownCar.bodyType)
                    ForEach(shownCar.extraDetails.keys.sorted(), id: \.self) { key in
                        DetailLine(label: key, value: shownCar.extraDetails[key])
                    }
                    if shownCar.engineWarranty { Label("Engine warranty available", systemImage: "checkmark.shield") }
                    if shownCar.loanAvailable { Label("Loan options available", systemImage: "banknote") }
                    if let videoPlayer {
                        VideoPlayer(player: videoPlayer).frame(height: 220)
                    }
                    HStack {
                        Link("Call", destination: URL(string: "tel:+919912445588")!)
                        Link("WhatsApp", destination: URL(string: "https://wa.me/919912445588")!)
                        ShareLink(item: URL(string: "https://cars365.co/inventory/\(shownCar.slug ?? shownCar.id)/")!)
                    }
                    if let description = shownCar.description, !description.isEmpty {
                        Divider()
                        Text("About this car").font(.title3.bold())
                        Text(description).font(.body).foregroundStyle(Cars365Style.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .background(Cars365Style.canvas)
        .safeAreaInset(edge: .bottom) {
            if !shownCar.isSold {
                Button {
                    if auth.session == nil {
                        pendingAction = .enquire
                        showingSignIn = true
                    } else { showingEnquiry = true }
                } label: {
                    Text("Ask about this car")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .foregroundStyle(.white)
                .background(Cars365Style.green, in: RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
            }
        }
        .navigationTitle("Car details")
        .onChange(of: detail?.engineVideoURL) { value in videoPlayer = value.map(AVPlayer.init(url:)) }
        .onDisappear { videoPlayer?.pause() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    if auth.session == nil {
                        pendingAction = .save
                        showingSignIn = true
                    }
                    else { Task { await auth.toggleFavorite(carId: car.id) } }
                } label: {
                    Image(systemName: auth.savedCarIds.contains(car.id) ? "heart.fill" : "heart")
                }
                .accessibilityLabel(auth.savedCarIds.contains(car.id) ? "Remove saved car" : "Save car")
            }
        }
        .sheet(isPresented: $showingSignIn, onDismiss: {
            if auth.session != nil {
                switch pendingAction {
                case .save: Task { await auth.toggleFavorite(carId: car.id) }
                case .enquire: showingEnquiry = true
                case nil: break
                }
            }
            pendingAction = nil
        }) {
            SignInScreen(auth: auth) { showingSignIn = false }
        }
        .sheet(isPresented: $showingEnquiry) {
            EnquiryScreen(auth: auth, car: shownCar)
        }
        .task(id: car.id) {
            do { detail = try await inventory.detail(for: car) }
            catch { detailError = "Latest details are unavailable. Showing the listing information." }
        }
    }
}

private struct EnquiryScreen: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var auth: AuthStore
    let car: Car
    @State private var message = ""
    @State private var idempotencyKey = UUID().uuidString
    @State private var busy = false
    @State private var submitted = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(car.name).font(.headline)
                    Text(car.priceText).foregroundStyle(Cars365Style.green)
                }
                if submitted {
                    Section {
                        Label("Enquiry sent", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Cars365Style.green)
                        Text("CARS 365 will contact you about this car.")
                    }
                } else {
                    Section("Your message") {
                        TextEditor(text: $message)
                            .frame(minHeight: 120)
                            .accessibilityLabel("Enquiry message")
                    }
                    if let errorMessage {
                        Section { Text(errorMessage).foregroundStyle(.red) }
                    }
                    Section {
                        Button {
                            Task {
                                busy = true
                                defer { busy = false }
                                do {
                                    try await auth.createEnquiry(carId: car.id,
                                        message: message.trimmingCharacters(in: .whitespacesAndNewlines),
                                        idempotencyKey: idempotencyKey)
                                    submitted = true
                                    errorMessage = nil
                                } catch { errorMessage = error.localizedDescription }
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if busy { ProgressView().padding(.trailing, 8) }
                                Text("Send enquiry").fontWeight(.semibold)
                                Spacer()
                            }
                        }
                        .disabled(busy || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .navigationTitle("Ask about this car")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(submitted ? "Done" : "Cancel") { dismiss() }
                }
            }
        }
        .tint(Cars365Style.green)
    }
}

private struct DetailLine: View {
    let label: String
    let value: String?

    var body: some View {
        if let value, !value.isEmpty {
            HStack(alignment: .firstTextBaseline) {
                Text(LocalizedStringKey(label)).foregroundStyle(Cars365Style.secondary)
                Spacer()
                Text(value).foregroundStyle(Cars365Style.ink).multilineTextAlignment(.trailing)
            }
            .font(.subheadline)
        }
    }
}

struct ErrorNotice: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(message).font(.footnote).foregroundStyle(Cars365Style.ink)
            Spacer()
            Button("Retry", action: retry).font(.footnote.bold())
        }
        .padding(14)
        .glassPanel()
    }
}

struct EmptyState: View {
    let title: String
    let symbol: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Cars365Style.green)
            Text(title).font(.headline).foregroundStyle(Cars365Style.ink)
            Text(message).font(.subheadline).foregroundStyle(Cars365Style.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 190)
        .padding(20)
    }
}
