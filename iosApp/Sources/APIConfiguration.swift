import Foundation

enum APIConfiguration {
    // Both mobile apps use the existing CARS 365 admin and Worker.
    #if DEBUG || STAGING
    static let isTesting = true
    static let baseURL = URL(string: "https://markandeya-car-bazar-api-staging.adminmarkandeyacarbazar.workers.dev/")!
    #else
    static let isTesting = false
    static let baseURL = URL(string: "https://api.cars365.co/")!
    #endif
}
