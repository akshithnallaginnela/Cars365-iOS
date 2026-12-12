import SwiftUI
import UIKit

enum Cars365Style {
    static let green = Color(red: 26 / 255, green: 139 / 255, blue: 75 / 255)
    static let ink = Color.primary
    static let secondary = Color.secondary
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let paleGreen = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.08, green: 0.22, blue: 0.12, alpha: 1)
            : UIColor(red: 236 / 255, green: 248 / 255, blue: 229 / 255, alpha: 1)
    })
}

private enum AppTab: Hashable {
    case home, buy, sell, loans, profile
}

@main
struct Cars365App: App {
    @UIApplicationDelegateAdaptor(Cars365AppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var inventory = InventoryStore()
    @StateObject private var auth = AuthStore()
    @ObservedObject private var dealer = DealerStore.shared
    @State private var tab: AppTab = .home
    @AppStorage("app.language") private var language = "en"
    @ObservedObject private var push = PushNotifications.shared

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                NavigationStack {
                    HomeScreen(inventory: inventory, openBuy: { tab = .buy })
                        .toolbar { NavigationLink("Auctions") { AuctionsScreen(auth: auth, inventory: inventory) } }
                        .navigationDestination(for: Car.self) { car in
                            CarDetailScreen(car: car, inventory: inventory, auth: auth)
                        }
                }
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)

                NavigationStack {
                    BuyCarsScreen(inventory: inventory)
                        .navigationDestination(for: Car.self) { car in
                            CarDetailScreen(car: car, inventory: inventory, auth: auth)
                        }
                }
                .tabItem { Label("Buy Cars", systemImage: "magnifyingglass") }
                .tag(AppTab.buy)

                NavigationStack {
                    ServiceGate(enabled: dealer.config.sellEnabled, message: dealer.config.maintenanceMessage) { SellFlowScreen(auth: auth) }
                }
                    .tabItem { Label("Sell", systemImage: "tag") }
                    .tag(AppTab.sell)

                NavigationStack {
                    ServiceGate(enabled: dealer.config.loansEnabled, message: dealer.config.maintenanceMessage) { LoansScreen(auth: auth) }
                }
                    .tabItem { Label("Loans", systemImage: "banknote") }
                    .tag(AppTab.loans)

                NavigationStack { ProfileScreen(auth: auth, inventory: inventory) }
                    .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                    .tag(AppTab.profile)
            }
            .tint(Cars365Style.green)
            .environment(\.locale, Locale(identifier: language))
            .id(language)
            .task { await auth.loadFavorites() }
            .sheet(isPresented: Binding(get: { push.route != nil }, set: { if !$0 { push.route = nil } })) {
                NotificationDestination(route: push.route ?? "enquiries", auth: auth, inventory: inventory)
            }
            .task { await dealer.refresh() }
            .task(id: auth.customer?.id) { await PushNotifications.shared.bind(auth: auth) }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    Task { await PushNotifications.shared.bind(auth: auth); await dealer.refresh(); await inventory.refresh() }
                }
            }
        }
    }
}
