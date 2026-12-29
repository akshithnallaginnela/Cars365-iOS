import SwiftUI
import UIKit

struct CarFilters: Equatable {
    var brands: Set<String> = []
    var fuels: Set<String> = []
    var transmissions: Set<String> = []
    var bodyTypes: Set<String> = []
    var priceMin: Int?
    var priceMax: Int?
    var yearMin: Int?
    var yearMax: Int?
    var kmMax: Int?
    var count: Int { brands.count + fuels.count + transmissions.count + bodyTypes.count + (priceMin != nil || priceMax != nil ? 1 : 0) + (yearMin != nil || yearMax != nil ? 1 : 0) + (kmMax != nil ? 1 : 0) }
    func contains(_ car: Car) -> Bool {
        func selected(_ values: Set<String>, _ value: String?) -> Bool {
            values.isEmpty || values.contains { $0.localizedCaseInsensitiveCompare(value ?? "") == .orderedSame }
        }
        return selected(brands, car.brand) && selected(fuels, car.fuelType)
            && selected(transmissions, car.transmission) && selected(bodyTypes, car.bodyType)
            && (priceMin == nil || car.price >= priceMin!) && (priceMax == nil || car.price <= priceMax!)
            && (yearMin == nil || (car.year ?? 0) >= yearMin!) && (yearMax == nil || (car.year ?? Int.max) <= yearMax!)
            && (kmMax == nil || (car.mileage ?? Int.max) <= kmMax!)
    }
}

struct BuyCarsScreen: View {
    @ObservedObject var inventory: InventoryStore
    var onBack: (() -> Void)? = nil
    @State private var query = ""
    @State private var filters = CarFilters()
    @State private var sorting = "sort_default"
    @State private var showingFilters = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var auth: AuthStore
    private let sortKeys = ["sort_default", "sort_price_low_high", "sort_price_high_low", "sort_year_newest", "sort_km_lowest"]
    private let prices: [(String, Int?, Int?)] = [("all_prices", nil, nil), ("under_3l", nil, 300_000), ("price_3l_5l", 300_000, 500_000), ("price_5l_10l", 500_000, 1_000_000), ("price_10l_20l", 1_000_000, 2_000_000), ("above_20l", 2_000_000, nil)]
    private var cars: [Car] {
        var result = inventory.cars.filter { car in
            filters.contains(car) && (query.isEmpty || [car.name, car.brand ?? "", car.model ?? ""].contains { $0.localizedCaseInsensitiveContains(query) })
        }
        switch sorting {
        case "sort_price_low_high": result.sort { $0.price < $1.price }
        case "sort_price_high_low": result.sort { $0.price > $1.price }
        case "sort_year_newest": result.sort { ($0.year ?? 0) > ($1.year ?? 0) }
        case "sort_km_lowest": result.sort { ($0.mileage ?? Int.max) < ($1.mileage ?? Int.max) }
        default: break
        }
        return result
    }

    var body: some View {
        GeometryReader { geometry in
        let contentWidth = min(geometry.size.width, UIScreen.main.bounds.width)
        VStack(spacing: 0) {
            SankrantiScreenHeader(title: AndroidCopy.text("buy_cars_title"), onBack: onBack)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    VStack(spacing: 11) {
                        HStack(spacing: 10) {
                            MaterialIcon(name: "search", size: 24).foregroundStyle(Cars365Style.green)
                            TextField(AndroidCopy.text("search_placeholder"), text: $query, prompt: Text(AndroidCopy.text("search_placeholder")).foregroundColor(Cars365Style.secondary)).font(Cars365Style.font(14))
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                            if !query.isEmpty { Button { query = "" } label: { MaterialIcon(name: "close", size: 20) }.accessibilityLabel("Clear search") }
                        }.padding(.horizontal, 16).frame(height: 56)
                            .background(Color(hex: 0xFFFCF5), in: Capsule()).overlay(Capsule().stroke(SankrantiStyle.gold.opacity(0.8)))
                            .shadow(color: SankrantiStyle.gold.opacity(0.16), radius: 4, y: 2)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(Array(prices.enumerated()), id: \.offset) { _, price in
                                    let active = filters.priceMin == price.1 && filters.priceMax == price.2
                                    Button {
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
                                            filters.priceMin = active ? nil : price.1
                                            filters.priceMax = active ? nil : price.2
                                        }
                                    } label: { filterChip(AndroidCopy.text(price.0), selected: active) }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    SankrantiPageHeading(title: AndroidCopy.text("browse_by_brand"))
                    AndroidBrandRail(selection: $filters.brands)
                    SankrantiDivider()
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 8) { resultSummary; Spacer(minLength: 0); resultControls }
                        VStack(alignment: .leading, spacing: 8) { resultSummary; resultControls }
                    }
                    if filters.count > 0 { Button("Clear all") { filters = CarFilters() }.font(Cars365Style.font(12, .semibold)) }
                    if let error = inventory.errorMessage { ErrorNotice(message: error) { Task { await inventory.refresh() } } }
                    if inventory.isLoading && inventory.cars.isEmpty {
                        ProgressView("Loading cars…").frame(maxWidth: .infinity, minHeight: 160)
                    } else if cars.isEmpty {
                        EmptyState(title: AndroidCopy.text("no_cars_found"), symbol: "car.side", message: AndroidCopy.text("try_adjusting_filters"))
                    } else {
                        ForEach(cars.filter { !$0.isSold }) { car in inventoryLink(car, width: contentWidth - 32) }
                        if cars.contains(where: \.isSold) {
                            Text("Sold cars").font(Cars365Style.font(18, .bold)).padding(.top, 20)
                            ForEach(cars.filter(\.isSold)) { car in inventoryLink(car, width: contentWidth - 32) }
                        }
                        if inventory.hasMore {
                            Button("Load more cars") { Task { await inventory.loadNextPage() } }.buttonStyle(BrandButtonStyle(outlined: true)).disabled(inventory.isLoadingMore)
                        }
                    }
                }.padding(16).frame(width: contentWidth, alignment: .leading)
            }.refreshable { await inventory.refresh() }
        }.background(Cars365Style.canvas).toolbar(.hidden, for: .navigationBar)
            .task { await inventory.loadIfNeeded() }
            .sheet(isPresented: $showingFilters) {
                CarFilterSheet(cars: inventory.cars, committed: filters) { filters = $0; showingFilters = false }
            }
        }
    }

    private var resultSummary: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(cars.count) cars").font(Cars365Style.font(19, .bold)).foregroundStyle(SankrantiStyle.maroon)
            Text("Browsing as \(auth.customer?.city?.isEmpty == false ? auth.customer!.city! : "Hyderabad")").font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary)
            if let date = inventory.lastSuccessfulSyncAt {
                Text(Date().timeIntervalSince(date) < 60 ? "Synced just now" : "Updated \(date.formatted(.relative(presentation: .numeric)))").font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary)
            }
        }
    }

    private var resultControls: some View {
        HStack(spacing: 8) {
            Menu {
                ForEach(sortKeys, id: \.self) { key in Button(AndroidCopy.text(key)) { sorting = key } }
            } label: {
                HStack(spacing: 4) { Text(AndroidCopy.text(sorting)); MaterialIcon(name: "expand_more", size: 16) }
                    .font(Cars365Style.font(12, .bold)).lineLimit(1)
                    .padding(.horizontal, 10).frame(minHeight: 38)
                    .background(Cars365Style.paleGreen, in: Capsule())
            }
            Button { showingFilters = true } label: {
                HStack(spacing: 5) { MaterialIcon(name: "filter_list", size: 19); Text(filters.count == 0 ? AndroidCopy.text("filters") : "\(AndroidCopy.text("filters")) (\(filters.count))").font(Cars365Style.font(12, .bold)) }
                    .padding(.horizontal, 10).frame(minHeight: 38).background(Cars365Style.paleGreen, in: Capsule())
            }.buttonStyle(FestivalPressStyle()).foregroundStyle(Cars365Style.green).accessibilityIdentifier("inventory.filters")
        }
    }

    private func inventoryLink(_ car: Car, width: CGFloat) -> some View {
        NavigationLink(value: car) { CarRow(car: car, width: width) }.buttonStyle(.plain)
            .accessibilityIdentifier("inventory.car.\(car.id)")
            .task { await inventory.loadMore(whenShowing: car) }
    }
}

func filterChip(_ title: String, selected: Bool) -> some View {
    Text(title).font(Cars365Style.font(12)).foregroundStyle(Cars365Style.ink)
        .padding(.horizontal, 12).frame(minHeight: 32)
        .background(selected ? Cars365Style.paleGreen : Color(hex: 0xFFF9EF), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Cars365Style.green : Cars365Style.border))
}

struct CarRow: View {
    let car: Car
    var width: CGFloat? = nil
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var signingIn = false
    var body: some View {
        let cardWidth = min(width ?? UIScreen.main.bounds.width - 36, UIScreen.main.bounds.width - 32)
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                CarPhoto(url: car.coverImage?.thumbnailURL)
                    .frame(width: cardWidth, height: cardWidth * 0.65)
                    .background(Color(hex: 0xF8F2E8)).clipped()
                if car.isSold {
                    Color.black.opacity(0.28)
                    Image("sold_out_badge").resizable().scaledToFit().frame(width: 174, height: 72).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Button {
                    if auth.session == nil { signingIn = true }
                    else { Task { await auth.toggleFavorite(carId: car.id) } }
                } label: {
                    MaterialIcon(name: auth.savedCarIds.contains(car.id) ? "favorite" : "favorite_border", size: 22)
                        .foregroundStyle(auth.savedCarIds.contains(car.id) ? Color(hex: 0xDC2626) : .white)
                        .scaleEffect(auth.savedCarIds.contains(car.id) && !reduceMotion ? 1.12 : 1)
                        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.62), value: auth.savedCarIds.contains(car.id))
                        .frame(width: 44, height: 44).background(Color.black.opacity(0.22), in: Circle())
                }.buttonStyle(.plain).padding(8).accessibilityLabel(auth.savedCarIds.contains(car.id) ? "Remove saved car" : "Save car")
                SankrantiPot().scaleEffect(0.57).frame(width: 36, height: 44)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(7)
            }.frame(width: cardWidth, height: cardWidth * 0.65).clipped()
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(car.priceText).font(Cars365Style.font(20, .bold))
                    if let original = car.originalPrice {
                        Text("₹" + original.formatted(.number.locale(Locale(identifier: "en_IN")))).font(Cars365Style.font(12)).strikethrough().foregroundStyle(Cars365Style.secondary)
                        let discount = Int((Double(original - car.price) * 100 / Double(original)).rounded(.down))
                        if discount > 0 { Text("\(discount)% off").font(Cars365Style.font(11, .semibold)).foregroundStyle(Color(hex: 0x15803D)).padding(.horizontal, 6).padding(.vertical, 3).background(Color(hex: 0xDCFCE7), in: RoundedRectangle(cornerRadius: 6)) }
                    }
                }
                Text(car.year.map { "\($0) \(car.name)" } ?? car.name).font(Cars365Style.font(16, .bold)).lineLimit(2)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach([car.mileageText, car.fuelType, car.transmission, car.ownership, car.bodyType].compactMap { $0 }, id: \.self) { value in
                            Text(value).font(Cars365Style.font(11)).padding(.horizontal, 8).padding(.vertical, 5)
                                .background(Color(hex: 0xF8EDDF), in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
                if !car.isSold && (car.engineWarranty || car.loanAvailable) {
                    HStack {
                        if car.loanAvailable { Label(AndroidCopy.text("loan_available"), systemImage: "building.columns").font(Cars365Style.font(11)).foregroundStyle(Cars365Style.green) }
                        Spacer()
                        if car.engineWarranty { Image("engine_warranty_badge").resizable().scaledToFit().frame(width: 72, height: 72) }
                    }
                }
            }.frame(width: cardWidth - 24, alignment: .leading).padding(12)
        }.frame(width: cardWidth, alignment: .leading)
            .foregroundStyle(Cars365Style.ink).background(Color(hex: 0xFFF8EB))
            .clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(SankrantiStyle.gold.opacity(0.8)))
            .shadow(color: SankrantiStyle.maroon.opacity(0.08), radius: 4, y: 2)
            .sheet(isPresented: $signingIn) { SignInScreen(auth: auth) { signingIn = false } }
    }
}

private struct CarFilterSheet: View {
    let cars: [Car]
    let apply: (CarFilters) -> Void
    @State private var draft: CarFilters
    @Environment(\.dismiss) private var dismiss
    init(cars: [Car], committed: CarFilters, apply: @escaping (CarFilters) -> Void) {
        self.cars = cars; self.apply = apply; _draft = State(initialValue: committed)
    }
    private var maxPrice: Double { Double(max(1_000_000, cars.map(\.price).max() ?? 1_000_000)) }
    private var minYear: Double { Double(cars.compactMap(\.year).min() ?? 1990) }
    private var maxYear: Double { Double(cars.compactMap(\.year).max() ?? Calendar.current.component(.year, from: Date())) }
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Cars365Style.border).frame(width: 40, height: 4).padding(.top, 10)
            HStack {
                Text(AndroidCopy.text("filters")).font(Cars365Style.font(20, .bold))
                Spacer()
                Button("Reset") { draft = CarFilters() }
                Button { dismiss() } label: { MaterialIcon(name: "close").frame(width: 44, height: 44) }.accessibilityLabel("Close filters")
            }.padding(.horizontal, 20)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    choices("Brands", values: Array(Set(cars.compactMap(\.brand))).sorted(), selection: $draft.brands)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Price range").font(Cars365Style.font(16, .semibold))
                        Text("₹\(draft.priceMin ?? 0) – ₹\(draft.priceMax ?? Int(maxPrice))").font(Cars365Style.font(13))
                        DualRangeSlider(lower: Binding(get: { Double(draft.priceMin ?? 0) }, set: { draft.priceMin = Int($0) }), upper: Binding(get: { Double(draft.priceMax ?? Int(maxPrice)) }, set: { draft.priceMax = Int($0) }), bounds: 0...maxPrice, step: 10_000)
                    }
                    choices("Fuel type", values: ["Petrol", "Diesel", "CNG", "Electric", "Hybrid"], selection: $draft.fuels)
                    choices("Transmission", values: ["Manual", "Automatic"], selection: $draft.transmissions)
                    choices("Body type", values: Array(Set(cars.compactMap(\.bodyType))).sorted(), selection: $draft.bodyTypes)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Year").font(Cars365Style.font(16, .semibold))
                        Text("\(draft.yearMin ?? Int(minYear)) – \(draft.yearMax ?? Int(maxYear))").font(Cars365Style.font(13))
                        DualRangeSlider(lower: Binding(get: { Double(draft.yearMin ?? Int(minYear)) }, set: { draft.yearMin = Int($0) }), upper: Binding(get: { Double(draft.yearMax ?? Int(maxYear)) }, set: { draft.yearMax = Int($0) }), bounds: minYear...max(minYear, maxYear), step: 1)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Maximum kilometres").font(Cars365Style.font(16, .semibold))
                        Text(draft.kmMax.map { "\($0) km" } ?? "Any distance").font(Cars365Style.font(13))
                        Slider(value: Binding(get: { Double(draft.kmMax ?? max(100_000, cars.compactMap(\.mileage).max() ?? 100_000)) }, set: { draft.kmMax = Int($0) }), in: 0...Double(max(100_000, cars.compactMap(\.mileage).max() ?? 100_000)), step: 1_000)
                    }
                }.padding(20)
            }
            Button("Apply filters") { apply(draft) }.buttonStyle(BrandButtonStyle()).padding(16)
        }.background(SankrantiStyle.cream).tint(Cars365Style.green)
    }
    private func choices(_ title: String, values: [String], selection: Binding<Set<String>>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(Cars365Style.font(16, .semibold))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), alignment: .leading)], alignment: .leading, spacing: 8) {
                ForEach(values, id: \.self) { value in
                    Button {
                        if selection.wrappedValue.contains(value) { selection.wrappedValue.remove(value) }
                        else { selection.wrappedValue.insert(value) }
                    } label: { filterChip(value, selected: selection.wrappedValue.contains(value)) }.buttonStyle(.plain)
                }
            }
        }
    }
}

private struct DualRangeSlider: View {
    @Binding var lower: Double
    @Binding var upper: Double
    let bounds: ClosedRange<Double>
    let step: Double
    var body: some View {
        GeometryReader { geometry in
            let width = max(1, geometry.size.width - 24)
            let span = max(1, bounds.upperBound - bounds.lowerBound)
            let left = CGFloat((lower - bounds.lowerBound) / span) * width + 12
            let right = CGFloat((upper - bounds.lowerBound) / span) * width + 12
            ZStack(alignment: .leading) {
                Capsule().fill(Cars365Style.border).frame(height: 4)
                Capsule().fill(Cars365Style.green).frame(width: max(0, right - left), height: 4).offset(x: left)
                thumb.offset(x: left - 12).gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("range")).onChanged { value in lower = min(upper, valueAt(value.location.x, width: width, span: span)) })
                    .accessibilityElement().accessibilityLabel("Minimum").accessibilityValue("\(Int(lower))")
                    .accessibilityAdjustableAction { lower = min(upper, max(bounds.lowerBound, lower + ($0 == .increment ? step : -step))) }
                thumb.offset(x: right - 12).gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("range")).onChanged { value in upper = max(lower, valueAt(value.location.x, width: width, span: span)) })
                    .accessibilityElement().accessibilityLabel("Maximum").accessibilityValue("\(Int(upper))")
                    .accessibilityAdjustableAction { upper = max(lower, min(bounds.upperBound, upper + ($0 == .increment ? step : -step))) }
            }.frame(height: 44).coordinateSpace(name: "range")
        }.frame(height: 44)
    }
    private var thumb: some View { Circle().fill(Cars365Style.green).frame(width: 24, height: 24) }
    private func valueAt(_ x: CGFloat, width: CGFloat, span: Double) -> Double {
        let value = bounds.lowerBound + Double((x - 12) / width) * span
        return min(bounds.upperBound, max(bounds.lowerBound, (value / step).rounded() * step))
    }
}
