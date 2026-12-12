import Foundation
import SwiftUI
import AVKit

private struct GlassPanel: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(.white.opacity(0.55), lineWidth: 1))
        }
    }
}

private extension View {
    func glassPanel() -> some View { modifier(GlassPanel()) }
}

struct HomeScreen: View {
    @ObservedObject var inventory: InventoryStore
    let openBuy: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("CARS 365")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(Cars365Style.green)
                    Text("Find your next car.")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Cars365Style.ink)
                    Text("Browse the latest cars from CARS 365.")
                        .font(.body)
                        .foregroundStyle(Cars365Style.secondary)
                    Button(action: openBuy) {
                        Label("Explore cars", systemImage: "arrow.right")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                    .background(Cars365Style.green, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.top, 5)
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Fresh arrivals").font(.title2.bold())
                        Spacer()
                        Button("See all", action: openBuy).font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Cars365Style.ink)
                    if inventory.isLoading && inventory.cars.isEmpty {
                        ProgressView("Loading cars…")
                            .frame(maxWidth: .infinity, minHeight: 160)
                    } else if inventory.cars.isEmpty {
                        EmptyState(title: "No cars to show yet", symbol: "car.side",
                            message: "Check again shortly for new listings.")
                    } else {
                        ForEach(Array(inventory.cars.prefix(4))) { car in
                            NavigationLink(value: car) { CarRow(car: car) }
                                .buttonStyle(.plain)
                        }
                    }
                    if let error = inventory.errorMessage {
                        ErrorNotice(message: error, retry: { Task { await inventory.refresh() } })
                    }
                }
                HomeDealerContent()
            }
            .padding(18)
        }
        .background(Cars365Style.canvas)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .task { await inventory.loadIfNeeded() }
        .refreshable { await inventory.refresh() }
    }
}

private enum PriceBand: String, CaseIterable, Identifiable {
    case all = "All prices"
    case under3 = "Under 3L"
    case threeTo5 = "3L–5L"
    case fiveTo10 = "5L–10L"
    case over10 = "10L+"
    var id: Self { self }

    func contains(_ price: Int) -> Bool {
        switch self {
        case .all: return true
        case .under3: return price < 300_000
        case .threeTo5: return price >= 300_000 && price < 500_000
        case .fiveTo10: return price >= 500_000 && price < 1_000_000
        case .over10: return price >= 1_000_000
        }
    }
}

struct BuyCarsScreen: View {
    @ObservedObject var inventory: InventoryStore
    @State private var searchText = ""
    @State private var priceBand: PriceBand = .all
    @State private var selectedBrand: String?
    @State private var fuel = ""
    @State private var transmission = ""
    @State private var bodyType = ""
    @State private var order = "Newest"

    private var brands: [String] {
        Array(Set(inventory.cars.compactMap(\.brand).filter { !$0.isEmpty })).sorted()
    }

    private var visibleCars: [Car] {
        inventory.cars.filter { car in
            priceBand.contains(car.price)
                && (selectedBrand == nil || car.brand == selectedBrand)
                && (fuel.isEmpty || car.fuelType == fuel)
                && (transmission.isEmpty || car.transmission == transmission)
                && (bodyType.isEmpty || car.bodyType == bodyType)
                && (searchText.isEmpty || car.name.localizedCaseInsensitiveContains(searchText)
                    || (car.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
                    || (car.model?.localizedCaseInsensitiveContains(searchText) ?? false))
        }.sorted { left, right in
            switch order {
            case "Price: low to high": return left.price < right.price
            case "Price: high to low": return left.price > right.price
            case "Year: newest first": return (left.year ?? 0) > (right.year ?? 0)
            case "Kilometres: low to high": return (left.mileage ?? Int.max) < (right.mileage ?? Int.max)
            default: return false
            }
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(PriceBand.allCases) { band in
                            Button(LocalizedStringKey(band.rawValue)) { priceBand = band }
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 15)
                                .padding(.vertical, 10)
                                .background(priceBand == band ? Cars365Style.paleGreen : .white,
                                    in: Capsule())
                                .overlay(Capsule().strokeBorder(
                                    priceBand == band ? Cars365Style.green : .gray.opacity(0.18)))
                                .foregroundStyle(priceBand == band ? Cars365Style.green : Cars365Style.ink)
                        }
                    }
                }
                if !brands.isEmpty {
                    Menu {
                        Button("All brands") { selectedBrand = nil }
                        ForEach(brands, id: \.self) { brand in
                            Button(brand) { selectedBrand = brand }
                        }
                    } label: {
                        Label(selectedBrand ?? "All brands", systemImage: "line.3.horizontal.decrease")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .glassPanel()
                    }
                }
                Menu("Filters and sort") {
                    Picker("Fuel", selection: $fuel) {
                        Text("All fuels").tag("")
                        ForEach(["Petrol", "Diesel", "CNG", "Electric", "Hybrid"], id: \.self) { Text(LocalizedStringKey($0)).tag($0) }
                    }
                    Picker("Transmission", selection: $transmission) {
                        Text("All transmissions").tag("")
                        ForEach(["Manual", "Automatic"], id: \.self) { Text(LocalizedStringKey($0)).tag($0) }
                    }
                    Picker("Body", selection: $bodyType) {
                        Text("All body types").tag("")
                        ForEach(Array(Set(inventory.cars.compactMap(\.bodyType))).sorted(), id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Sort", selection: $order) {
                        ForEach(["Newest", "Price: low to high", "Price: high to low", "Year: newest first", "Kilometres: low to high"], id: \.self) { Text(LocalizedStringKey($0)).tag($0) }
                    }
                    Button("Reset filters") { fuel = ""; transmission = ""; bodyType = ""; selectedBrand = nil; priceBand = .all }
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("\(visibleCars.count) cars")
                        .font(.title2.bold())
                    Spacer()
                    if inventory.isLoading { ProgressView() }
                }
                .foregroundStyle(Cars365Style.ink)
                if let error = inventory.errorMessage {
                    ErrorNotice(message: error, retry: { Task { await inventory.refresh() } })
                }
                if inventory.isLoading && inventory.cars.isEmpty {
                    ProgressView("Loading cars…")
                        .frame(maxWidth: .infinity, minHeight: 190)
                } else if visibleCars.isEmpty {
                    EmptyState(title: "No matching cars", symbol: "car.side",
                        message: "Try another search, brand or price range.")
                } else {
                    ForEach(visibleCars) { car in
                        NavigationLink(value: car) { CarRow(car: car) }
                            .buttonStyle(.plain)
                            .task { await inventory.loadMore(whenShowing: car) }
                    }
                    if inventory.isLoadingMore {
                        ProgressView().frame(maxWidth: .infinity).padding()
                    }
                }
            }
            .padding(18)
            if inventory.hasMore {
                Button("Load more cars") { Task { await inventory.loadNextPage() } }
                    .disabled(inventory.isLoadingMore).padding(.bottom, 20)
            }
        }
        .background(Cars365Style.canvas)
        .navigationTitle("Buy Cars")
        .searchable(text: $searchText, prompt: "Search brand or model")
        .task { await inventory.loadIfNeeded() }
        .refreshable { await inventory.refresh() }
    }
}

struct CarRow: View {
    let car: Car

    var body: some View {
        HStack(spacing: 14) {
            CarPhoto(url: car.coverImage?.thumbnailURL)
                .frame(width: 112, height: 98)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 7) {
                Text(car.name)
                    .font(.headline)
                    .lineLimit(2)
                    .foregroundStyle(Cars365Style.ink)
                Text(car.priceText)
                    .font(.headline)
                    .foregroundStyle(Cars365Style.green)
                Text([car.year.map { String($0) }, car.mileageText, car.fuelType]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .lineLimit(2)
                    .foregroundStyle(Cars365Style.secondary)
                if car.isSold { Text("Sold").font(.caption.weight(.semibold)).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

private struct CarPhoto: View {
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

private struct ErrorNotice: View {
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

private struct EmptyState: View {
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
