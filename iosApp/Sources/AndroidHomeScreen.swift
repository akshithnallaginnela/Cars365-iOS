import SwiftUI

struct HomeScreen: View {
    @ObservedObject var inventory: InventoryStore
    @ObservedObject var auth: AuthStore
    let openBuy: () -> Void
    let openSell: () -> Void
    let openLoans: () -> Void
    @ObservedObject private var dealer = DealerStore.shared
    @State private var selectedBrand: String?
    private let brands = ["Maruti Suzuki", "Hyundai", "Honda", "Tata", "Toyota", "Kia", "Mahindra", "MG", "Skoda", "Volkswagen", "Renault", "Nissan", "Ford", "BMW", "Mercedes", "Audi"]

    private var homeCars: [Car] {
        let filtered = inventory.cars.filter { selectedBrand == nil || ($0.brand ?? "").localizedCaseInsensitiveCompare(selectedBrand!) == .orderedSame }
        let available = filtered.filter { $0.status == "published" }
        if APIConfiguration.isTesting && available.isEmpty { return Array(filtered.filter(\.isSold).prefix(1)) }
        return available
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                VStack(spacing: 8) {
                    BrandTopBar(auth: auth, inventory: inventory)
                    HomeCampaigns(auth: auth, inventory: inventory, openBuy: openBuy)
                }
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        utility("home_sell_title", detail: "home_sell_detail", art: "home_sell_car", fill: 0xFFF3F6, action: openSell)
                        utility("nav_loans", detail: "home_loan_detail", art: "home_loan_wallet", fill: 0xF4F3FF, action: openLoans)
                    }
                    HStack(spacing: 8) {
                        Button(action: openBuy) {
                            VStack(alignment: .leading, spacing: 2) {
                                Image("home_buy_cars").resizable().scaledToFit().frame(maxWidth: .infinity).frame(height: 34)
                                AndroidLabel(key: "home_buy_title", size: 13, weight: .bold).padding(.horizontal, 10)
                                HStack(alignment: .bottom) {
                                    AndroidLabel(key: "home_buy_detail", size: 11).foregroundStyle(Cars365Style.secondary)
                                    Spacer(minLength: 0)
                                    MaterialIcon(name: "keyboard_arrow_right", size: 19).foregroundStyle(Cars365Style.green)
                                        .frame(width: 23, height: 23).background(Cars365Style.green.opacity(0.1), in: Circle())
                                }.padding(.horizontal, 10).padding(.bottom, 5)
                            }.frame(maxWidth: .infinity, minHeight: 90).background(Color(hex: 0xECF8F2), in: RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(.plain)
                        NavigationLink { AuctionsScreen(auth: auth, inventory: inventory) } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                MaterialIcon(name: "timer", size: 19).foregroundStyle(Color(hex: 0xC36B00))
                                Text("Auction Cars").font(Cars365Style.font(14, .bold))
                                Text("Book fast · Limited time").font(Cars365Style.font(10)).foregroundStyle(Cars365Style.secondary)
                            }.padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 90, alignment: .leading)
                                .background(Color(hex: 0xFFF1BD), in: RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal, 16)

                VStack(alignment: .leading, spacing: 8) {
                    sectionHeading("browse_by_brand", action: openBuy)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(brands, id: \.self) { brand in
                                Button { selectedBrand = selectedBrand == brand ? nil : brand } label: {
                                    VStack(spacing: 5) {
                                        Image(brandAsset(brand)).resizable().scaledToFit().padding(7)
                                            .frame(width: 58, height: 58)
                                            .background(selectedBrand == brand ? Cars365Style.paleGreen : .white, in: RoundedRectangle(cornerRadius: 12))
                                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selectedBrand == brand ? Cars365Style.green : Cars365Style.border))
                                        Text(brand).font(Cars365Style.font(10, .medium)).lineLimit(1).frame(width: 68)
                                    }
                                }.buttonStyle(.plain).accessibilityAddTraits(selectedBrand == brand ? .isSelected : [])
                            }
                        }.padding(.horizontal, 2)
                    }
                }.padding(.horizontal, 16)

                VStack(alignment: .leading, spacing: 12) {
                    sectionHeading("home_available_cars", action: openBuy)
                    if inventory.isLoading && inventory.cars.isEmpty {
                        ProgressView("Loading cars…").frame(maxWidth: .infinity, minHeight: 120)
                    } else if homeCars.isEmpty {
                        EmptyState(title: AndroidCopy.text("no_cars_found"), symbol: "car.side", message: AndroidCopy.text("new_listings_soon"))
                    } else {
                        if let first = homeCars.first {
                            NavigationLink(value: first) {
                                HStack(spacing: 10) {
                                    CarPhoto(url: first.coverImage?.thumbnailURL).frame(width: 96, height: 66).clipped()
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(first.name).font(Cars365Style.font(13, .bold)).lineLimit(1)
                                        Text(first.isSold ? "Sold out" : first.priceText).font(Cars365Style.font(13, .bold))
                                            .foregroundStyle(first.isSold ? Color(hex: 0xDC2626) : Cars365Style.green)
                                    }
                                    Spacer(minLength: 0)
                                    MaterialIcon(name: "keyboard_arrow_right", size: 18).foregroundStyle(Cars365Style.green).padding(.trailing, 8)
                                }.padding(4).background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Cars365Style.border)).clipShape(RoundedRectangle(cornerRadius: 14))
                            }.buttonStyle(.plain)
                        }
                        ForEach(Array(homeCars.dropFirst())) { car in
                            NavigationLink(value: car) { CarRow(car: car) }.buttonStyle(.plain)
                        }
                    }
                    if let error = inventory.errorMessage { ErrorNotice(message: error) { Task { await inventory.refresh() } } }
                }.padding(.horizontal, 16)
                HomeDealerContent().padding(.horizontal, 16)
            }.padding(.bottom, 24)
        }.background(Color.white).toolbar(.hidden, for: .navigationBar)
            .task { await inventory.loadIfNeeded() }.refreshable { await inventory.refresh() }
    }

    private func utility(_ key: String, detail: String, art: String, fill: UInt32, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    AndroidLabel(key: key, size: 12, weight: .bold).lineLimit(1)
                    AndroidLabel(key: detail, size: 10).foregroundStyle(Cars365Style.secondary).lineLimit(1)
                }.frame(maxWidth: .infinity, alignment: .leading)
                Image(art).resizable().scaledToFit().frame(width: 40, height: 40)
            }.padding(.horizontal, 9).frame(maxWidth: .infinity).frame(height: 58)
                .background(Color(hex: fill), in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain)
    }

    private func sectionHeading(_ key: String, action: @escaping () -> Void) -> some View {
        HStack {
            AndroidLabel(key: key, size: 18, weight: .bold)
            Spacer()
            Button(action: action) {
                HStack(spacing: 4) { AndroidLabel(key: "view_all", size: 14, weight: .bold); MaterialIcon(name: "arrow_forward", size: 16) }
            }.buttonStyle(.plain).foregroundStyle(Cars365Style.green).frame(minHeight: 40)
        }
    }
}

func brandAsset(_ name: String) -> String {
    "brand_" + (name == "Maruti Suzuki" ? "maruti" : name.lowercased().replacingOccurrences(of: " ", with: "_"))
}

private struct HomeCampaigns: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    let openBuy: () -> Void
    @ObservedObject private var dealer = DealerStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    private let bundled = ["home_banner_cars_new_logo", "home_banner_inventory_new_logo", "home_banner_offers_new_logo"]
    private var remote: [DealerMedia] { dealer.media.filter { $0.slot == "home_banner" }.sorted { ($0.sortOrder, $0.id) < ($1.sortOrder, $1.id) } }
    private var count: Int { (remote.isEmpty ? bundled.count : remote.count) + 1 }
    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                NavigationLink { AuctionsScreen(auth: auth, inventory: inventory) } label: {
                    ZStack(alignment: .leading) {
                        LinearGradient(colors: [Color(hex: 0x053C1F), Color(hex: 0x087D38), Color(hex: 0x07512A)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        Image("home_buy_cars").resizable().scaledToFit().frame(width: 140, height: 140).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        MaterialIcon(name: "timer", size: 24).foregroundStyle(Color(hex: 0xFFD84C)).padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("RAPID").font(Cars365Style.font(20, .black)).italic().foregroundStyle(.white)
                            Text("AUCTION CARS").font(Cars365Style.font(17, .black)).italic().foregroundStyle(Color(hex: 0xFFDC53)).lineLimit(1)
                            Text("Book fast · Fixed price").font(Cars365Style.font(10)).foregroundStyle(.white)
                            Text("Explore now  →").font(Cars365Style.font(10, .bold)).padding(.horizontal, 10).padding(.vertical, 4)
                                .foregroundStyle(Color(hex: 0x103820)).background(Color(hex: 0xFFD84C), in: RoundedRectangle(cornerRadius: 7)).padding(.top, 5)
                        }.padding(.leading, 16).padding(.trailing, 112)
                    }.clipShape(RoundedRectangle(cornerRadius: 14))
                }.buttonStyle(.plain).tag(0).accessibilityLabel("Explore auction cars")
                ForEach(1..<count, id: \.self) { index in
                    if remote.isEmpty {
                        Button(action: openBuy) { Image(bundled[index - 1]).resizable().scaledToFit() }.buttonStyle(.plain).tag(index)
                    } else {
                        Button(action: openBuy) {
                            AsyncImage(url: URL(string: remote[index - 1].url)) { image in image.resizable().scaledToFit() }
                                placeholder: { Color.white }
                        }.buttonStyle(.plain).tag(index)
                    }
                }
            }.tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 128).padding(.horizontal, 16)
            HStack(spacing: 5) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule().fill(page == index ? Cars365Style.green : Cars365Style.border).frame(width: page == index ? 14 : 6, height: 5)
                }
            }.frame(height: 20).accessibilityHidden(true)
        }.onChange(of: count) { page = min(page, $0 - 1) }.task(id: page) {
            guard !reduceMotion, !ProcessInfo.processInfo.arguments.contains("--ui-public-capture") else { return }
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            if !Task.isCancelled { withAnimation { page = (page + 1) % count } }
        }
    }
}
