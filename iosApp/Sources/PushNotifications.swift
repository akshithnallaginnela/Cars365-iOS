import Combine
import SwiftUI
import UIKit
import UserNotifications
import FirebaseCore
import FirebaseMessaging

struct PushPreferences: Codable {
    var inventory = true
    var offers = true
    var marketing = false
    var updates = true
}

@MainActor
final class PushNotifications: NSObject, ObservableObject {
    static let shared = PushNotifications()
    @Published var preferences = PushPreferences()
    @Published var registered = false
    @Published var busy = false
    @Published var message: String?
    @Published var route: String?
    private(set) var token: String?
    weak var auth: AuthStore?
    private var owner: String?
    // A tap that cold-launches the app arrives before bind(auth:) runs.
    private var pendingTap: [AnyHashable: Any]?
    var configured: Bool { FirebaseApp.app() != nil }

    /// Like Android, ask once per install at launch: notifications first, then approximate location.
    /// iOS only shows each system prompt while the status is still undetermined.
    func askAtLaunch() async {
        let center = UNUserNotificationCenter.current()
        if await center.notificationSettings().authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
            if let auth { await bind(auth: auth) }
        }
        CityLocation.askAtLaunch()
    }

    func bind(auth: AuthStore) async {
        self.auth = auth
        if owner != auth.customer?.id {
            owner = auth.customer?.id
            preferences = owner.flatMap { UserDefaults.standard.data(forKey: "push.preferences.\($0)") }
                .flatMap { try? JSONDecoder().decode(PushPreferences.self, from: $0) } ?? PushPreferences()
            registered = false
        }
        if let tap = pendingTap, auth.customer != nil {
            pendingTap = nil
            _ = accept(tap, open: true)
        }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
            UIApplication.shared.registerForRemoteNotifications()
        }
        await sync()
    }

    func receivedToken(_ value: String?) {
        token = value
        Task { await sync() }
    }

    func enable() async {
        guard configured else { message = "Notifications are not available in this build yet."; return }
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            guard granted else { message = "Allow notifications in iPhone Settings to receive updates."; return }
            UIApplication.shared.registerForRemoteNotifications()
            await sync()
        } catch { message = error.localizedDescription }
    }

    static let soundTest = "cars365.sound-test"

    /// Testing builds only: a local notification, so the sound can be heard without push (which needs a paid Apple account).
    func testSound() async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else {
            message = "Allow notifications in iPhone Settings to receive updates."; return
        }
        let content = UNMutableNotificationContent()
        content.title = "CARS 365"
        content.body = "Test notification sound"
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "cars365_notification.wav"))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: Self.soundTest, content: content, trigger: trigger))
            message = "Test notification in 5 seconds. Lock the iPhone to hear it in the background."
        } catch { message = error.localizedDescription }
    }

    func sync() async {
        guard !busy else { return }
        guard DealerStore.shared.config.notificationsEnabled else { return }
        guard let auth, let owner = auth.customer?.id, let token, configured else { return }
        busy = true
        defer { busy = false }

        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else {
            // FCM may issue a token even after the user denies system notification permission.
            // Do not keep registering that device for pushes the user cannot receive.
            let _: PushRegistration? = try? await auth.apiRequest("api/v1/me/notifications", method: "DELETE",
                body: MobileAPI.body(["token": token]))
            guard auth.customer?.id == owner else { return }
            registered = false
            return
        }

        do {
            let _: PushRegistration = try await auth.apiRequest("api/v1/me/notifications", method: "PUT",
                body: MobileAPI.body(["token": token, "inventory": preferences.inventory,
                    "offers": preferences.offers, "marketing": preferences.marketing, "updates": preferences.updates]))
            guard auth.customer?.id == owner else { return }
            UserDefaults.standard.set(try JSONEncoder().encode(preferences), forKey: "push.preferences.\(owner)")
            registered = true
            message = "Notification preferences saved."
        } catch { registered = false; message = error.localizedDescription }
    }

    func unregister(auth: AuthStore) async {
        if let token, auth.session != nil {
            let _: PushRegistration? = try? await auth.apiRequest("api/v1/me/notifications", method: "DELETE",
                body: MobileAPI.body(["token": token]))
        }
        registered = false
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        if configured { try? await Messaging.messaging().deleteToken() }
        token = nil
    }

    func accept(_ data: [AnyHashable: Any], open: Bool) -> Bool {
        if open && auth?.customer == nil { pendingTap = data; return false }
        guard let expected = data["customerId"] as? String, expected == auth?.customer?.id,
              let kind = data["type"] as? String else { return false }
        let allowed: Bool
        switch kind {
        case "application_update": allowed = preferences.updates
        case "loan_offer", "sale": allowed = preferences.offers
        case "marketing": allowed = preferences.marketing
        default: allowed = preferences.inventory
        }
        guard allowed else { return false }
        if open, let raw = data["url"] as? String, let url = URL(string: raw),
            ["cars365.co", "www.cars365.co", "api.cars365.co"].contains(url.host ?? ""),
            ["/auctions/", "/cars/", "/inventory/"].contains(where: { url.path.hasPrefix($0) }) {
            route = url.path
        } else if open, let destination = data["route"] as? String {
            if destination == "enquiries" || destination == "sell" || destination == "loans" { route = destination }
            else if destination == "buy" { route = "buy" }
            else if destination == "profile" { route = "enquiries" }
            else if let url = URL(string: destination), ["cars365.co", "api.cars365.co"].contains(url.host ?? "") {
                route = url.path
            } else if destination.hasPrefix("/") && !destination.hasPrefix("//") { route = destination }
        }
        return true
    }
}

private struct PushRegistration: Decodable { let registered: Bool }

final class Cars365AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
           let options = FirebaseOptions(contentsOfFile: path), options.bundleID == Bundle.main.bundleIdentifier {
            FirebaseApp.configure(options: options)
            Messaging.messaging().delegate = self
        }
        return true
    }
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        if FirebaseApp.app() != nil { Messaging.messaging().apnsToken = deviceToken }
    }
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        Task { @MainActor in PushNotifications.shared.message = "This iPhone could not register for notifications. Please try again." }
    }
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        Task { @MainActor in PushNotifications.shared.receivedToken(fcmToken) }
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        Task { @MainActor in
            let show = notification.request.identifier == PushNotifications.soundTest
                || PushNotifications.shared.accept(notification.request.content.userInfo, open: false)
            completionHandler(show ? [.banner, .list, .sound] : [])
        }
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void) {
        Task { @MainActor in
            _ = PushNotifications.shared.accept(response.notification.request.content.userInfo, open: true)
            completionHandler()
        }
    }
}

struct NotificationsScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject private var push = PushNotifications.shared
    var body: some View {
        Form {
            Section {
                Toggle("Car and auction updates", isOn: $push.preferences.inventory)
                Toggle("Loan offers", isOn: $push.preferences.offers)
                Toggle("Marketing messages", isOn: $push.preferences.marketing)
                Toggle("Sell and loan request status", isOn: $push.preferences.updates)
            }
            Section {
                Button("Enable iPhone notifications") { Task { await push.enable() } }
                Button("Save preferences") { Task { await push.sync() } }.disabled(push.busy || !push.configured)
                Link("Open iPhone Settings", destination: URL(string: UIApplication.openSettingsURLString)!)
                if APIConfiguration.isTesting {
                    Button("Test notification sound") { Task { await push.testSound() } }
                }
                if push.busy { ProgressView() }
                if let message = push.message { Text(message).font(.footnote) }
                Text(push.registered ? "This iPhone is registered for updates." : "This iPhone is not registered for updates yet.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Notifications")
        .task { await push.bind(auth: auth) }
    }
}
