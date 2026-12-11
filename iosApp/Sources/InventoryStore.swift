import Combine
import Foundation

struct CarImage: Decodable {
    let url: String?
    let thumbnailUrl: String?
    let altText: String?
    let isCover: Bool?

    var fullURL: URL? { url.flatMap(URL.init(string:)) }
    var thumbnailURL: URL? { (thumbnailUrl ?? url).flatMap(URL.init(string:)) }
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
}

struct Car: Identifiable, Hashable {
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
    }

    static func == (lhs: Car, rhs: Car) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var coverImage: CarImage? { images.first(where: { $0.isCover == true }) ?? images.first }
    var isSold: Bool { status.lowercased() == "sold" }
    var priceText: String { price.formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN"))) }
    var mileageText: String? { mileage.map { "\($0.formatted(.number.locale(Locale(identifier: "en_IN")))) km" } }
}

private struct Envelope<Payload: Decodable>: Decodable {
    let ok: Bool
    let data: Payload?
    let error: String?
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

    var errorDescription: String? {
        switch self {
        case .server(let message): return message
        case .invalidResponse: return "Car information could not be loaded. Please try again."
        }
    }
}

private struct CarsAPI {
    private func get<Payload: Decodable>(_ path: String, cursor: String? = nil) async throws -> Payload {
        var components = URLComponents(url: APIConfiguration.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if path == "api/v1/cars" {
            var query = [URLQueryItem(name: "limit", value: "30")]
            if let cursor { query.append(URLQueryItem(name: "cursor", value: cursor)) }
            components.queryItems = query
        }
        guard let url = components.url else { throw InventoryError.invalidResponse }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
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
    private var hasLoaded = false
    private var nextCursor: String?
    private let api = CarsAPI()

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await refresh()
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await api.cars()
            cars = page.cars
            nextCursor = page.nextCursor
            hasLoaded = true
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadMore(whenShowing car: Car) async {
        guard car.id == cars.last?.id, let cursor = nextCursor,
              !isLoading, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        do {
            let page = try await api.cars(cursor: cursor)
            let existing = Set(cars.map(\.id))
            cars.append(contentsOf: page.cars.filter { !existing.contains($0.id) })
            nextCursor = page.nextCursor
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func detail(for car: Car) async throws -> Car {
        try await api.car(id: car.slug ?? car.id)
    }

    func car(id: String) async throws -> Car {
        try await api.car(id: id)
    }
}
