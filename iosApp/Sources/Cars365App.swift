import SwiftUI

enum Cars365Style {
    static let green = Color(red: 26 / 255, green: 139 / 255, blue: 75 / 255)
    static let ink = Color(red: 31 / 255, green: 41 / 255, blue: 51 / 255)
    static let secondary = Color(red: 75 / 255, green: 85 / 255, blue: 99 / 255)
    static let canvas = Color(red: 249 / 255, green: 250 / 255, blue: 249 / 255)
    static let paleGreen = Color(red: 236 / 255, green: 248 / 255, blue: 229 / 255)
}

private enum AppTab: Hashable {
    case home, buy, sell, loans, profile
}

@main
struct Cars365App: App {
    @StateObject private var inventory = InventoryStore()
    @StateObject private var auth = AuthStore()
    @State private var tab: AppTab = .home

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                NavigationStack {
                    HomeScreen(inventory: inventory, openBuy: { tab = .buy })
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

                NavigationStack { SellScreen(auth: auth) }
                    .tabItem { Label("Sell", systemImage: "tag") }
                    .tag(AppTab.sell)

                NavigationStack { LoansScreen(auth: auth) }
                    .tabItem { Label("Loans", systemImage: "banknote") }
                    .tag(AppTab.loans)

                NavigationStack { ProfileScreen(auth: auth, inventory: inventory) }
                    .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                    .tag(AppTab.profile)
            }
            .tint(Cars365Style.green)
            .task { await auth.loadFavorites() }
        }
    }
}
