import SwiftUI
import UIKit
import CoreText

enum AppTab: String, CaseIterable, Hashable {
    case home, buy, sell, loans, profile
    var label: String {
        switch self {
        case .home: return AndroidCopy.text("nav_home")
        case .buy: return AndroidCopy.text("nav_buy_cars")
        case .sell: return AndroidCopy.text("nav_sell")
        case .loans: return AndroidCopy.text("nav_loans")
        case .profile: return AndroidCopy.text("nav_profile")
        }
    }
    var icon: String {
        switch self {
        case .home: return "home"
        case .buy: return "search"
        case .sell: return "sell"
        case .loans: return "account_balance"
        case .profile: return "person"
        }
    }
}

@main
struct Cars365App: App {
    init() {
        for name in ["Roboto-Regular", "MaterialIcons-Regular"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") ?? Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }
    @UIApplicationDelegateAdaptor(Cars365AppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var inventory = InventoryStore()
    @StateObject private var auth = AuthStore()
    @ObservedObject private var dealer = DealerStore.shared
    @ObservedObject private var push = PushNotifications.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab: AppTab = .home
    @State private var showingSplash = true
    @AppStorage("app.language") private var language = "en"

    private var publicCapture: Bool {
        #if DEBUG
        // UI-test catalogue preview does not create a session or unlock private APIs.
        return ProcessInfo.processInfo.arguments.contains("--ui-public-capture")
        #else
        return false
        #endif
    }

    private var splashCapture: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--ui-splash-capture")
        #else
        return false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                Group {
                    if !publicCapture && (auth.session == nil || auth.customer?.profileComplete == false) {
                        SignInScreen(auth: auth, canDismiss: false) { }
                    } else { customerTabs }
                }
                if showingSplash {
                    SankrantiSplashScreen()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .font(Cars365Style.font()).foregroundStyle(Cars365Style.ink)
            .tint(Cars365Style.green).preferredColorScheme(.light)
            .environmentObject(auth).environmentObject(inventory)
            .environment(\.locale, Locale(identifier: language)).id(language)
            .task {
                guard showingSplash, !splashCapture else { return }
                try? await Task.sleep(nanoseconds: 1_700_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) {
                    showingSplash = false
                }
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled else { return }
                // UI tests pass --ui-testing so system permission alerts do not cover the screens they drive.
                if !ProcessInfo.processInfo.arguments.contains("--ui-testing") { await push.askAtLaunch() }
            }
            .task { if auth.session != nil { await auth.loadProfile() } }
            .task { await inventory.loadIfNeeded() }
            .task { await auth.loadFavorites(); await dealer.refresh() }
            .task(id: auth.customer?.id) { await push.bind(auth: auth) }
            .sheet(isPresented: Binding(get: { push.route != nil }, set: { if !$0 { push.route = nil } })) {
                NotificationDestination(route: push.route ?? "enquiries", auth: auth, inventory: inventory)
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    Task { await inventory.refresh() }
                    Task { await push.bind(auth: auth) }
                    Task { await dealer.refresh() }
                }
            }
        }
    }

    private var customerTabs: some View {
        Group {
            if #available(iOS 26.0, *) {
                appTabView
                    .tint(SankrantiStyle.green)
            } else {
                VStack(spacing: 0) {
                    appTabView
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    FestivalTabBar(selection: $tab)
                }
            }
        }
        .onChange(of: tab) { selected in
            if selected == .home || selected == .buy { Task { await inventory.refresh() } }
        }
    }

    private var appTabView: some View {
        TabView(selection: $tab) {
            NavigationStack {
                HomeScreen(inventory: inventory, auth: auth,
                    openBuy: { tab = .buy }, openSell: { tab = .sell }, openLoans: { tab = .loans })
                    .navigationDestination(for: Car.self) {
                        CarDetailScreen(car: $0, inventory: inventory, auth: auth)
                            .toolbar(.hidden, for: .tabBar)
                    }
            }.modifier(LegacyTabBarVisibility()).tabItem { Label(AppTab.home.label, systemImage: "house") }.tag(AppTab.home)
            NavigationStack {
                BuyCarsScreen(inventory: inventory, onBack: { tab = .home })
                    .navigationDestination(for: Car.self) {
                        CarDetailScreen(car: $0, inventory: inventory, auth: auth)
                            .toolbar(.hidden, for: .tabBar)
                    }
            }.modifier(LegacyTabBarVisibility()).tabItem { Label(AppTab.buy.label, systemImage: "magnifyingglass") }.tag(AppTab.buy)
            NavigationStack {
                ServiceGate(enabled: dealer.config.sellEnabled, message: dealer.config.maintenanceMessage) {
                    SellLandingScreen(auth: auth)
                }
            }.modifier(LegacyTabBarVisibility()).tabItem { Label(AppTab.sell.label, systemImage: "tag") }.tag(AppTab.sell)
            NavigationStack {
                ServiceGate(enabled: dealer.config.loansEnabled, message: dealer.config.maintenanceMessage) {
                    LoansLandingScreen(auth: auth, inventory: inventory, openBuy: { tab = .buy })
                }
            }.modifier(LegacyTabBarVisibility()).tabItem { Label(AppTab.loans.label, systemImage: "banknote") }.tag(AppTab.loans)
            NavigationStack {
                ProfileScreen(auth: auth, inventory: inventory)
            }.modifier(LegacyTabBarVisibility()).tabItem { Label(AppTab.profile.label, systemImage: "person.crop.circle") }.tag(AppTab.profile)
        }
    }
}

private struct LegacyTabBarVisibility: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content.toolbar(.hidden, for: .tabBar)
        }
    }
}
