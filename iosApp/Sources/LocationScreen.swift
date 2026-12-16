import SwiftUI
import CoreLocation
import Combine

@MainActor
final class CityLocation: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var city = ""
    @Published var location: CLLocation?
    @Published var message: String?
    @Published var busy = false
    private let manager = CLLocationManager()
    // Kept alive for the whole app run: the system prompt is dismissed if its manager is released.
    private static let launchManager = CLLocationManager()
    /// Permission only; nothing is stored or sent until the customer consents on the Location screen.
    static func askAtLaunch() {
        if launchManager.authorizationStatus == .notDetermined { launchManager.requestWhenInUseAuthorization() }
    }
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    func locate() {
        busy = true
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        default: busy = false; message = "Location is unavailable. Enter your city manually or change iPhone Settings."
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if busy && [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) { manager.requestLocation() }
        if [.denied, .restricted].contains(manager.authorizationStatus) { busy = false }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let value = locations.last, value.horizontalAccuracy > 0,
            abs(value.timestamp.timeIntervalSinceNow) < 120 else { busy = false; return }
        Task {
            defer { busy = false }
            do {
                let places = try await CLGeocoder().reverseGeocodeLocation(value)
                city = places.first?.locality ?? places.first?.administrativeArea ?? ""
                location = value
            } catch { message = "Your city could not be detected. Enter it manually." }
        }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        busy = false
        message = "Your location could not be found. Enter your city manually."
    }
}

struct LocationScreen: View {
    @ObservedObject var auth: AuthStore
    @StateObject private var locator = CityLocation()
    @State private var agreed = false
    @State private var sending = false
    @State private var message: String?
    var body: some View {
        AndroidForm {
            AndroidSection {
                Text("Choose your city manually or use approximate location. If you agree, CARS 365 stores your city and detected coordinates, makes them available to authorized staff, and exports them to its Google Sheets follow-up system.")
                    .font(Cars365Style.font(12))
                Link("Read Privacy Policy", destination: URL(string: "https://cars365.co/privacy/")!)
                Toggle("I agree to this location storage and sharing.", isOn: $agreed)
            }
            AndroidSection {
                TextField("City", text: $locator.city).textContentType(.addressCity)
                Button("Detect approximate location") { locator.locate() }.disabled(!agreed || locator.busy)
                if locator.busy { ProgressView() }
                if let message = locator.message { Text(message).font(Cars365Style.font(12)) }
            }
            AndroidSection {
                Button("Save city") { Task { await save() } }
                    .disabled(!agreed || locator.city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || sending)
                Button("Withdraw location consent", role: .destructive) { Task { await withdraw() } }.disabled(sending)
                if sending { ProgressView() }
                if let message { Text(message).font(Cars365Style.font(12)) }
            }
        }
        .androidPageTitle("Location")
        .onAppear { locator.city = auth.customer?.city ?? "" }
        .onChange(of: agreed) { value in if !value { locator.location = nil } }
    }
    private func save() async {
        guard agreed else { return }
        sending = true
        defer { sending = false }
        do {
            var values: [String: Any] = ["source": "manual", "city": locator.city,
                "consentGranted": true, "consentVersion": "ios-location-v1",
                "capturedAt": ISO8601DateFormatter().string(from: Date())]
            if let location = locator.location {
                values["source"] = "gps"
                values["latitude"] = location.coordinate.latitude
                values["longitude"] = location.coordinate.longitude
                values["accuracyMeters"] = location.horizontalAccuracy
            }
            let _: LocationReceipt = try await auth.apiRequest("api/v1/me/location", method: "POST", body: MobileAPI.body(values))
            message = "Your city has been saved."
            await auth.loadProfile()
        } catch { message = error.localizedDescription }
    }
    private func withdraw() async {
        sending = true
        defer { sending = false }
        do {
            let _: MobileAPI.Receipt = try await auth.apiRequest("api/v1/me/consents", method: "POST",
                body: MobileAPI.body(["purpose": "location", "action": "withdraw"]))
            message = "Location consent withdrawn."
            locator.location = nil
            agreed = false
        } catch { message = error.localizedDescription }
    }
}
private struct LocationReceipt: Decodable { let id: String? }
