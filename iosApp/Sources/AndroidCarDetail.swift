import Foundation
import SwiftUI
import AVKit

struct CarDetailScreen: View {
    private enum AccountAction { case save, enquire }
    let car: Car
    @ObservedObject var inventory: InventoryStore
    @ObservedObject var auth: AuthStore
    @ObservedObject private var dealer = DealerStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var detail: Car?
    @State private var detailReceivedAt: Date?
    @State private var detailError: String?
    @State private var showingSignIn = false
    @State private var showingContact = false
    @State private var pendingAction: AccountAction?
    @State private var category = "exterior"
    @State private var page = 0
    @State private var gallery: GallerySelection?
    @State private var engineVideo = false
    private var shownCar: Car {
        let listed = inventory.cars.first(where: { $0.id == car.id })
        guard let detail else { return listed ?? car }
        // The detail response has the complete current offer. A later inventory sync can supersede it.
        if let listed, let listSyncedAt = inventory.lastSuccessfulSyncAt,
           let detailReceivedAt, listSyncedAt > detailReceivedAt { return listed }
        return detail
    }
    private var shareURL: URL { URL(string: "https://cars365.co/inventory/\(shownCar.slug ?? shownCar.id)/")! }
    private var images: [CarImage] { shownCar.images.sorted { ($0.sortOrder ?? 0) < ($1.sortOrder ?? 0) } }
    private var groups: [(String, String)] {
        let base = [("exterior", "car_exterior"), ("interior", "car_interior"), ("engine", "car_engine")]
        return base + (photos("other").isEmpty ? [] : [("other", "car_other_photos")])
    }
    private var activePhotos: [CarImage] { photos(category) }
    private var missing: String { AndroidCopy.text("car_not_provided") }
    private var whatsappURL: URL {
        var components = URLComponents(url: dealer.whatsappURL, resolvingAgainstBaseURL: false)!
        let message = shownCar.isSold
            ? "Hi CARS 365, I saw the sold \(shownCar.name). Please contact me if a similar car becomes available.\n\(shareURL.absoluteString)"
            : "Hi CARS 365, I am interested in \(shownCar.name) (\(shownCar.priceText)). Please share more details.\n\(shareURL.absoluteString)"
        components.queryItems = [URLQueryItem(name: "text", value: message)]
        return components.url ?? dealer.whatsappURL
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SankrantiGarland().background(Cars365Style.canvas)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(groups, id: \.0) { group in
                            Button { category = group.0; page = 0 } label: {
                                filterChip(AndroidCopy.text(group.1), selected: category == group.0)
                            }.buttonStyle(.plain)
                        }
                    }.padding(.horizontal, 16).padding(.vertical, 10)
                }
                hero.clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(SankrantiStyle.gold, lineWidth: 1.4))
                    .padding(.horizontal, 12)
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        Text(shownCar.priceText).font(Cars365Style.font(27, .bold)).foregroundStyle(SankrantiStyle.green)
                        Spacer()
                        SankrantiFloatingKite(size: 24, variant: 1).frame(width: 30, height: 36)
                    }
                    Text(shownCar.year.map { "\($0) \(shownCar.name)" } ?? shownCar.name).font(Cars365Style.font(17, .bold)).foregroundStyle(SankrantiStyle.maroon)
                    if shownCar.isSold {
                        Text(AndroidCopy.text("car_sold_notice")).font(Cars365Style.font(16, .bold)).foregroundStyle(Color(hex: 0xDC2626))
                        Text(AndroidCopy.text("sold_future_contact" )).font(Cars365Style.font(13)).foregroundStyle(Cars365Style.secondary)
                    } else if detail != nil && (shownCar.engineWarranty || shownCar.loanAvailable) {
                        HStack(spacing: 12) {
                            if shownCar.engineWarranty {
                                Image("engine_warranty_badge").resizable().scaledToFit().frame(width: 84, height: 84)
                                    .accessibilityLabel("1 year engine warranty. Ask CARS 365 for terms.")
                            }
                            if shownCar.loanAvailable { Label(AndroidCopy.text("loan_available"), systemImage: "building.columns").font(Cars365Style.font(13)).foregroundStyle(Cars365Style.green) }
                        }
                    }
                    if let detailError { Text(detailError).font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary) }
                    if let error = auth.errorMessage { Text(error).font(Cars365Style.font(12)).foregroundStyle(.red) }
                    SankrantiPageHeading(title: AndroidCopy.text("vehicle_overview")).padding(.top, 4)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        fact("Manufacture year", value: shownCar.year.map(String.init), icon: "directions_car")
                        fact("Kilometres", value: shownCar.mileageText, icon: "speed")
                        fact("Fuel", value: shownCar.fuelType, icon: "local_gas_station")
                        fact("Transmission", value: shownCar.transmission, icon: "settings")
                        fact("Ownership", value: shownCar.ownership, icon: "person")
                        fact("Body type", value: shownCar.bodyType, icon: "directions_car")
                    }
                    SankrantiDivider()
                    ledger
                    if let url = shownCar.engineVideoURL {
                        AndroidCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Engine video").font(Cars365Style.font(16, .bold))
                                Button { engineVideo = true } label: { Label("Play engine video", systemImage: "play.circle.fill") }.buttonStyle(BrandButtonStyle(outlined: true))
                            }
                        }.sheet(isPresented: $engineVideo) { EngineVideoScreen(url: url) }
                    }
                    AndroidLabel(key: "car_photo_groups_title", size: 16, weight: .bold).padding(.top, 8)
                    condition("car_exterior", rows: [("car_body_paint_condition", "Body and paint")])
                    condition("car_interior", rows: [("car_seats_cabin_condition", "Seats and cabin"), ("car_ac_electrical_condition", "AC and electrical")])
                    condition("car_engine_transmission", rows: [("car_engine_condition", "Engine condition"), ("car_transmission_condition", "Transmission condition")])
                    condition("car_tyre_condition", rows: [("car_tyre_condition", "Tyres")])
                    condition("car_damage", rows: [("car_damage_location", "Damage location"), ("car_damage_severity", "Damage severity"), ("car_repair_status", "Repair status")], damage: true)
                    if let description = shownCar.description, !description.isEmpty {
                        Text("About this car").font(Cars365Style.font(16, .bold)).padding(.top, 8)
                        Text(description).font(Cars365Style.font(14)).foregroundStyle(Cars365Style.secondary)
                    }
                }.padding(16)
            }
        }.background(Cars365Style.canvas).toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 9) {
                    Button {
                        if auth.session == nil { pendingAction = .save; showingSignIn = true }
                        else { Task { await auth.toggleFavorite(carId: car.id) } }
                    } label: {
                        MaterialIcon(name: auth.savedCarIds.contains(car.id) ? "favorite" : "favorite_border", size: 24)
                            .foregroundStyle(SankrantiStyle.maroon).frame(width: 52, height: 52)
                            .background(Color(hex: 0xFFF0DF), in: Circle())
                    }.buttonStyle(FestivalPressStyle()).accessibilityLabel(auth.savedCarIds.contains(car.id) ? "Remove saved car" : "Save car")
                    Button { contact() } label: { HStack { MaterialIcon(name: "phone", size: 20); Text("Call") } }.buttonStyle(BrandButtonStyle(outlined: true))
                    Link(destination: whatsappURL) { Label("WhatsApp", systemImage: "message.fill") }.buttonStyle(BrandButtonStyle())
                }.padding(10).background(Cars365Style.canvas)
            }
            .navigationDestination(isPresented: $showingContact) { EnquiryScreen(auth: auth, car: shownCar) }
            .sheet(isPresented: $showingSignIn, onDismiss: finishAccountAction) { SignInScreen(auth: auth) { showingSignIn = false } }
            .fullScreenCover(item: $gallery) { FullCarGallery(selection: $0) }
            .onChange(of: category) { _ in page = 0 }
            .task(id: car.id) {
                detail = nil
                detailReceivedAt = nil
                do {
                    let latest = try await inventory.detail(for: car)
                    detail = latest
                    detailReceivedAt = Date()
                    detailError = nil
                }
                catch is CancellationError { }
                catch { detailError = "Latest details are unavailable. Showing the listing information." }
                if photos("exterior").isEmpty && !photos("other").isEmpty { category = "other" }
            }
    }

    private var hero: some View {
        ZStack(alignment: .top) {
            GeometryReader { geometry in
                if activePhotos.isEmpty {
                    Color(hex: 0xF5F5F5).overlay(AndroidLabel(key: "car_group_no_photos", size: 14).foregroundStyle(Cars365Style.secondary))
                } else {
                    TabView(selection: $page) {
                        ForEach(Array(activePhotos.enumerated()), id: \.offset) { index, image in
                            Button { openGallery(activePhotos, index: index) } label: {
                                CarPhoto(url: image.fullURL).frame(width: geometry.size.width, height: geometry.size.height)
                            }.buttonStyle(.plain).tag(index).accessibilityLabel(AndroidCopy.text("car_view_full_photo"))
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never))
                }
            }.aspectRatio(16 / 10, contentMode: .fit)
            if shownCar.isSold {
                Text("SOLD OUT").font(Cars365Style.font(20, .bold)).foregroundStyle(.white).padding(.horizontal, 20).padding(.vertical, 12)
                    .background(Color(hex: 0xDC2626), in: Capsule()).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            HStack(spacing: 8) {
                overlayButton("arrow_back", label: "Navigate back") { dismiss() }
                Spacer()
                overlayButton(auth.savedCarIds.contains(car.id) ? "favorite" : "favorite_border", label: auth.savedCarIds.contains(car.id) ? "Remove saved car" : "Save car") {
                    if auth.session == nil { pendingAction = .save; showingSignIn = true }
                    else { Task { await auth.toggleFavorite(carId: car.id) } }
                }
                ShareLink(item: shareURL) { MaterialIcon(name: "share", size: 22).foregroundStyle(.white).frame(width: 44, height: 44).background(Color.black.opacity(0.45), in: Circle()) }.accessibilityLabel("Share car")
            }.padding(.horizontal, 16).padding(.top, 8)
            if activePhotos.count > 1 {
                Text("\(page + 1) / \(activePhotos.count)").font(Cars365Style.font(12, .medium)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5).background(.black.opacity(0.55), in: Capsule())
                    .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
            SankrantiRangoli(size: 40).padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }
    private var ledger: some View {
        VStack(spacing: 0) {
            detailLine(AndroidCopy.text("manufacture_year"), shownCar.year.map(String.init) ?? missing)
            detailLine(AndroidCopy.text("car_registration_year_label"), shownCar.extraDetails["Registration year"] ?? missing)
            detailLine(AndroidCopy.text("car_valid_until_label"), shownCar.extraDetails["Registration valid until"] ?? missing)
            detailLine(AndroidCopy.text("car_fitness_report_label"), shownCar.extraDetails["Fitness report"] ?? missing)
            detailLine("Kilometres", shownCar.mileageText)
            detailLine("Fuel", shownCar.fuelType)
            detailLine("Mileage", shownCar.extraDetails["Mileage"])
            detailLine("Transmission", shownCar.transmission)
            detailLine("Ownership", shownCar.ownership)
            detailLine("Variant", shownCar.extraDetails["Variant"])
            detailLine("Body type", shownCar.bodyType)
            ForEach(["Color", "Seats", "Engine", "Power", "Torque", "Fuel tank", "Boot space", "Ground clearance", "Registration", "Insurance", "Maintenance"], id: \.self) { key in detailLine(key, shownCar.extraDetails[key]) }
        }
    }
    private func photos(_ group: String) -> [CarImage] {
        images.filter { image in
            let category = image.category?.lowercased() ?? ""
            return group == "other" ? !["exterior", "interior", "engine", "damage"].contains(category) : category == group
        }
    }
    private func fact(_ title: String, value: String?, icon: String) -> some View {
        VStack(spacing: 6) {
            MaterialIcon(name: icon, size: 22).foregroundStyle(Cars365Style.green)
            Text(value ?? missing).font(Cars365Style.font(12, .semibold)).lineLimit(2)
            Text(title).font(Cars365Style.font(10)).foregroundStyle(Cars365Style.secondary)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(Color(hex: 0xFFF0DF), in: RoundedRectangle(cornerRadius: 12))
    }
    @ViewBuilder private func detailLine(_ title: String, _ value: String?) -> some View {
        if let value, !value.isEmpty {
            HStack(alignment: .top, spacing: 12) {
                Text(title).foregroundStyle(Cars365Style.secondary).frame(width: 130, alignment: .leading)
                Text(value).frame(maxWidth: .infinity, alignment: .leading)
            }.font(Cars365Style.font(13)).padding(.vertical, 9)
            Divider().overlay(Cars365Style.border)
        }
    }
    private func condition(_ title: String, rows: [(String, String)], damage: Bool = false) -> some View {
        AndroidCard {
            VStack(alignment: .leading, spacing: 10) {
                AndroidLabel(key: title, size: 15, weight: .semibold)
                if damage {
                    let items = photos("damage")
                    if items.isEmpty { AndroidLabel(key: "car_no_damage_photos", size: 12).foregroundStyle(Cars365Style.secondary) }
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        Button { openGallery(items, index: index) } label: { CarPhoto(url: item.fullURL).aspectRatio(16 / 10, contentMode: .fit).clipped() }.buttonStyle(.plain)
                        if let comment = item.altText, !comment.isEmpty { Text(comment).font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary) }
                    }
                }
                ForEach(rows, id: \.0) { row in detailLine(AndroidCopy.text(row.0), shownCar.extraDetails[row.1] ?? missing) }
            }
        }
    }
    private func overlayButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { MaterialIcon(name: icon, size: 22).foregroundStyle(.white).frame(width: 44, height: 44).background(Color.black.opacity(0.45), in: Circle()) }.buttonStyle(.plain).accessibilityLabel(label)
    }
    private func contact() {
        if auth.session == nil { pendingAction = .enquire; showingSignIn = true }
        else { showingContact = true }
    }
    private func finishAccountAction() {
        defer { pendingAction = nil }
        guard auth.session != nil else { return }
        switch pendingAction {
        case .save: Task { await auth.toggleFavorite(carId: car.id) }
        case .enquire: showingContact = true
        case nil: break
        }
    }
    private func openGallery(_ images: [CarImage], index: Int) {
        let urls = images.compactMap(\.fullURL)
        if !urls.isEmpty { gallery = GallerySelection(urls: urls, initialIndex: min(index, urls.count - 1)) }
    }
}

struct GallerySelection: Identifiable {
    let id = UUID()
    let urls: [URL]
    let initialIndex: Int
}

private struct EngineVideoScreen: View {
    let url: URL
    @State private var player: AVPlayer?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 16) {
            HStack { Text("Engine video").font(Cars365Style.font(18, .bold)); Spacer(); Button("Close") { dismiss() } }.padding()
            if let player { VideoPlayer(player: player).aspectRatio(16 / 9, contentMode: .fit) }
            Button("Play / retry video") { player?.seek(to: .zero); player?.play() }.buttonStyle(BrandButtonStyle()).padding(.horizontal, 20)
            Link("Open in another player", destination: url).font(Cars365Style.font(14))
            Spacer()
        }.task { player = AVPlayer(url: url); player?.play() }.onDisappear { player?.pause() }
    }
}
