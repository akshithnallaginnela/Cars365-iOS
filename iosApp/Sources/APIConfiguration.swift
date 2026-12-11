import Foundation

enum APIConfiguration {
    // Both mobile apps use the existing CARS 365 admin and Worker.
    #if DEBUG
    static let baseURL = URL(string: "https://markandeya-car-bazar-api-staging.adminmarkandeyacarbazar.workers.dev/")!
    #else
    static let baseURL = URL(string: "https://api.cars365.co/")!
    #endif
}
