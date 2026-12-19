import Combine
import Foundation

struct CarImage: Codable, Hashable {
    let url: String?
    let thumbnailUrl: String?
    let altText: String?
    let isCover: Bool?
    let category: String?
    let sortOrder: Int?

    private func remoteURL(_ value: String?) -> URL? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty, let url = URL(string: value),
              ["https", "http"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else { return nil }
        return url
    }
    var fullURL: URL? { remoteURL(url) }
    var thumbnailURL: URL? { remoteURL(thumbnailUrl) ?? fullURL }
}

fileprivate struct CarDTO: Decodable {
    let id: String?
    let slug: String?
    let name: String?
    let brand: String?
    let model: String?
    let year: Int?
    let price: Int?
    let originalPrice: Int?
    let mileage: Int?
    let fuelType: String?
    let transmission: String?
    let ownership: String?
    let bodyType: String?
    let description: String?
    let status: String?
    let featured: Bool?
    let images: [CarImage]?
    let engineVideoUrl: String?
    let engineWarranty: Bool?
    let loanAvailable: Bool?
    let registrationYear: Int?
    let registrationValidityDate: String?
    let fitnessReport: String?
    let bodyPaintCondition: String?
    let tyreCondition: String?
    let seatsCabinCondition: String?
    let acElectricalCondition: String?
    let engineCondition: String?
    let transmissionCondition: String?
    let damageLocation: String?
    let damageSeverity: String?
    let repairStatus: String?
    let color: String?
    let engine: String?
    let power: String?
    let torque: String?
    let seating: Int?
    let bootSpace: String?
    let fuelTank: String?
    let fuelEconomy: String?
    let fuelEconomyKmpl: Double?
    let variant: String?
    let registration: String?
    let serviceHistory: String?
    let groundClearance: String?
    let insuranceAvailable: Bool?
    let insuranceType: String?
}

struct Car: Identifiable, Hashable, Codable {
    let id: String
    let slug: String?
    let name: String
    let brand: String?
    let model: String?
    let year: Int?
    let price: Int
    let originalPrice: Int?
    let mileage: Int?
    let fuelType: String?
    let transmission: String?
    let ownership: String?
    let bodyType: String?
    let description: String?
    let status: String
    let featured: Bool
    let images: [CarImage]
    let engineVideoURL: URL?
    let engineWarranty: Bool
    let loanAvailable: Bool
    let extraDetails: [String: String]

    fileprivate init?(_ dto: CarDTO) {
        guard let id = dto.id, !id.isEmpty,
              let name = dto.name, !name.isEmpty,
              let price = dto.price, price >= 0,
              let status = dto.status, !status.isEmpty else { return nil }
        self.id = id
        slug = dto.slug
        self.name = name
        brand = dto.brand
        model = dto.model
        year = dto.year
        self.price = price
        originalPrice = dto.originalPrice.flatMap { $0 > price ? $0 : nil }
        mileage = dto.mileage
        fuelType = dto.fuelType
        transmission = dto.transmission
        ownership = dto.ownership
        bodyType = dto.bodyType
        description = dto.description
        self.status = status
        featured = dto.featured ?? false
        images = dto.images ?? []
        engineVideoURL = dto.engineVideoUrl.flatMap(URL.init(string:))
        engineWarranty = dto.engineWarranty ?? false
        loanAvailable = dto.loanAvailable ?? false
        extraDetails = [
            "Registration year": dto.registrationYear.map(String.init),
            "Registration valid until": dto.registrationValidityDate,
            "Fitness report": dto.fitnessReport, "Body and paint": dto.bodyPaintCondition,
            "Tyres": dto.tyreCondition, "Seats and cabin": dto.seatsCabinCondition,
            "AC and electrical": dto.acElectricalCondition, "Engine condition": dto.engineCondition,
            "Transmission condition": dto.transmissionCondition, "Damage location": dto.damageLocation,
            "Damage severity": dto.damageSeverity, "Repair status": dto.repairStatus,
            "Color": dto.color, "Engine": dto.engine, "Power": dto.power, "Torque": dto.torque,
            "Seats": dto.seating.map(String.init), "Boot space": dto.bootSpace,
            "Fuel tank": dto.fuelTank, "Ground clearance": dto.groundClearance,
            "Mileage": dto.fuelEconomyKmpl.map { $0.formatted(.number.precision(.fractionLength(0...1))) + " kmpl" } ?? dto.fuelEconomy,
            "Variant": dto.variant ?? dto.model, "Registration": dto.registration,
            "Maintenance": dto.serviceHistory,
            "Insurance": dto.insuranceAvailable.map { $0 ? dto.insuranceType ?? "Yes" : "No" }
        ].compactMapValues { $0 }.filter { !$0.value.isEmpty }
    }

    var coverImage: CarImage? { images.first(where: { $0.isCover == true }) ?? images.first }
    var isSold: Bool { status.lowercased() == "sold" }
    var priceText: String { "₹" + price.formatted(.number.locale(Locale(identifier: "en_IN"))) }
    var mileageText: String? { mileage.map { "\($0.formatted(.number.locale(Locale(identifier: "en_IN")))) km" } }
}

private struct Envelope<Payload: Decodable>: Decodable {
    let ok: Bool
    let data: Payload?
    let error: String?
    let code: String?
}

private struct CarsPage: Decodable {
    let cars: [CarDTO]?
    let nextCursor: String?
    let hasMore: Bool?
}

private struct CarDetail: Decodable {
    let car: CarDTO?
}

private enum InventoryError: LocalizedError {
    case server(String)
    case invalidResponse
    case revisionChanged

    var errorDescription: String? {
        switch self {
        case .server(let message): return message
        case .invalidResponse: return "Car information could not be loaded. Please try again."
        case .revisionChanged: return "Inventory changed. Refreshing the latest cars."
        }
    }
}

private struct CarsAPI {
    let session: URLSession
    private func get<Payload: Decodable>(_ path: String, cursor: String? = nil) async throws -> Payload {
        var components = URLComponents(url: APIConfiguration.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if path == "api/v1/cars" {
            var query = [URLQueryItem(name: "limit", value: "30")]
            if let cursor { query.append(URLQueryItem(name: "cursor", value: cursor)) }
            components.queryItems = query
        }
        guard let url = components.url else { throw InventoryError.invalidResponse }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        let (data, response) = try await HTTPTransport.data(for: request, session: session)
        guard let http = response as? HTTPURLResponse else { throw InventoryError.invalidResponse }
        if http.statusCode == 409,
           let error = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           error["code"] as? String == "REVISION_CHANGED" {
            throw InventoryError.revisionChanged
        }
        guard (200..<300).contains(http.statusCode) else {
            throw InventoryError.server("The car service is unavailable. Please try again.")
        }
        let envelope: Envelope<Payload>
        do { envelope = try JSONDecoder().decode(Envelope<Payload>.self, from: data) }
        catch { throw InventoryError.invalidResponse }
        guard envelope.ok, let payload = envelope.data else {
            throw InventoryError.server(envelope.error ?? "The car service is unavailable. Please try again.")
        }
        return payload
    }

    func cars(cursor: String? = nil) async throws -> (cars: [Car], nextCursor: String?) {
        let page: CarsPage = try await get("api/v1/cars", cursor: cursor)
        guard let rawCars = page.cars else { throw InventoryError.invalidResponse }
        return (rawCars.compactMap(Car.init), page.hasMore == true ? page.nextCursor : nil)
    }

    func car(id: String) async throws -> Car {
        let detail: CarDetail = try await get("api/v1/cars/\(id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id)")
        guard let rawCar = detail.car, let car = Car(rawCar) else { throw InventoryError.invalidResponse }
        return car
    }
}

@MainActor
final class InventoryStore: ObservableObject {
    @Published private(set) var cars: [Car] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var lastSuccessfulSyncAt: Date?
    private var hasLoaded = false
    private var refreshTask: Task<Void, Never>?
    private var generation = UUID()
    private var nextCursor: String?
    private let api: CarsAPI
    private struct Snapshot: Codable { let cars: [Car]; let savedAt: Date }
    private let cacheURL: URL?
    var hasMore: Bool { nextCursor != nil }

    init(session: URLSession = .shared,
         cacheDirectory: URL? = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first) {
        api = CarsAPI(session: session)
        cacheURL = cacheDirectory?.appendingPathComponent(
            APIConfiguration.isTesting ? "inventory-staging-cache.json" : "inventory-live-cache.json")
        if let cacheURL, let data = try? Data(contentsOf: cacheURL),
           let saved = try? JSONDecoder().decode(Snapshot.self, from: data),
           Date().timeIntervalSince(saved.savedAt) < 7 * 86_400 {
            cars = saved.cars
            lastSuccessfulSyncAt = saved.savedAt
            errorMessage = "Showing saved inventory. Connect to refresh prices and availability."
        }
    }

    private func saveCache() {
        guard let cacheURL, let savedAt = lastSuccessfulSyncAt,
              let data = try? JSONEncoder().encode(Snapshot(cars: cars, savedAt: savedAt)) else { return }
        try? data.write(to: cacheURL, options: .atomic)
    }

    func loadNextPage() async {
        if let last = cars.last { await loadMore(whenShowing: last) }
    }

    func loadIfNeeded() async {
        if hasLoaded, let lastSuccessfulSyncAt,
           Date().timeIntervalSince(lastSuccessfulSyncAt) < 15, errorMessage == nil { return }
        await refresh()
    }

    func refresh() async {
        if let refreshTask { await refreshTask.value; return }
        isLoading = true
        errorMessage = nil
        generation = UUID()
        // A shared request survives the cancellation of a Home/Buy view task.
        let task = Task { await self.fetchFirstPage() }
        refreshTask = task
        await task.value
        refreshTask = nil
        isLoading = false
    }

    private func fetchFirstPage() async {
        do {
            let page = try await api.cars()
            cars = page.cars
            lastSuccessfulSyncAt = Date()
            saveCache()
            nextCursor = page.nextCursor
            hasLoaded = true
            errorMessage = nil
        } catch is CancellationError {
            // View disappearance is not a service failure.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadMore(whenShowing car: Car) async {
        guard car.id == cars.last?.id, let cursor = nextCursor,
              !isLoading, !isLoadingMore else { return }
        isLoadingMore = true
        let pageGeneration = generation
        defer { isLoadingMore = false }
        do {
            let page = try await api.cars(cursor: cursor)
            guard generation == pageGeneration else { return }
            let existing = Set(cars.map(\.id))
            cars.append(contentsOf: page.cars.filter { !existing.contains($0.id) })
            saveCache()
            nextCursor = page.nextCursor
            errorMessage = nil
        } catch InventoryError.revisionChanged {
            guard generation == pageGeneration else { return }
            await refresh()
        } catch is CancellationError {
        } catch {
            if generation == pageGeneration { errorMessage = error.localizedDescription }
        }
    }

    func detail(for car: Car) async throws -> Car {
        try await self.car(id: car.slug ?? car.id)
    }

    func car(id: String) async throws -> Car {
        let currentGeneration = generation
        let latest = try await api.car(id: id)
        if generation == currentGeneration, let index = cars.firstIndex(where: { $0.id == latest.id }) {
            cars[index] = latest
            saveCache()
        }
        return latest
    }
}
