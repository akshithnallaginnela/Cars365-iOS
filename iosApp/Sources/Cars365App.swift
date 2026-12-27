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

    var body: some Scene {
        WindowGroup {
            Group {
                if showingSplash {
                    Image("cars365_launch_logo").resizable().scaledToFit()
                        .frame(maxWidth: 320).padding(.horizontal, 40)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.white)
                } else if !publicCapture && (auth.session == nil || auth.customer?.profileComplete == false) {
                    SignInScreen(auth: auth, canDismiss: false) { }
                } else { customerTabs }
            }
            .font(Cars365Style.font()).foregroundStyle(Cars365Style.ink)
            .tint(Cars365Style.green).preferredColorScheme(.light)
            .environmentObject(auth).environmentObject(inventory)
            .environment(\.locale, Locale(identifier: language)).id(language)
            .task {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                showingSplash = false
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
        TabView(selection: $tab) {
            NavigationStack {
                HomeScreen(inventory: inventory, auth: auth,
                    openBuy: { tab = .buy }, openSell: { tab = .sell }, openLoans: { tab = .loans })
                    .safeAreaInset(edge: .bottom, spacing: 0) { FestivalTabBar(selection: $tab) }
                    .navigationDestination(for: Car.self) { CarDetailScreen(car: $0, inventory: inventory, auth: auth) }
            }.toolbar(.hidden, for: .tabBar).tabItem { Label(AppTab.home.label, systemImage: "house") }.tag(AppTab.home)
            NavigationStack {
                BuyCarsScreen(inventory: inventory, onBack: { tab = .home })
                    .safeAreaInset(edge: .bottom, spacing: 0) { FestivalTabBar(selection: $tab) }
                    .navigationDestination(for: Car.self) { CarDetailScreen(car: $0, inventory: inventory, auth: auth) }
            }.toolbar(.hidden, for: .tabBar).tabItem { Label(AppTab.buy.label, systemImage: "magnifyingglass") }.tag(AppTab.buy)
            NavigationStack {
                ServiceGate(enabled: dealer.config.sellEnabled, message: dealer.config.maintenanceMessage) {
                    SellLandingScreen(auth: auth)
                }.safeAreaInset(edge: .bottom, spacing: 0) { FestivalTabBar(selection: $tab) }
            }.toolbar(.hidden, for: .tabBar).tabItem { Label(AppTab.sell.label, systemImage: "tag") }.tag(AppTab.sell)
            NavigationStack {
                ServiceGate(enabled: dealer.config.loansEnabled, message: dealer.config.maintenanceMessage) {
                    LoansLandingScreen(auth: auth, inventory: inventory, openBuy: { tab = .buy })
                }.safeAreaInset(edge: .bottom, spacing: 0) { FestivalTabBar(selection: $tab) }
            }.toolbar(.hidden, for: .tabBar).tabItem { Label(AppTab.loans.label, systemImage: "banknote") }.tag(AppTab.loans)
            NavigationStack {
                ProfileScreen(auth: auth, inventory: inventory)
                    .safeAreaInset(edge: .bottom, spacing: 0) { FestivalTabBar(selection: $tab) }
            }.toolbar(.hidden, for: .tabBar).tabItem { Label(AppTab.profile.label, systemImage: "person.crop.circle") }.tag(AppTab.profile)
        }
        .onChange(of: tab) { selected in
            if selected == .home || selected == .buy { Task { await inventory.refresh() } }
        }
    }
}

private struct FestivalTabBar: View {
    @Binding var selection: AppTab
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 1) {
            ForEach(AppTab.allCases, id: \.self) { item in
                let selected = selection == item
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) { selection = item }
                } label: {
                    VStack(spacing: 2) {
                        MaterialIcon(name: item.icon, size: 24)
                        Text(item.label).font(Cars365Style.font(11, selected ? .bold : .medium))
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(selected ? SankrantiStyle.green : Color(hex: 0x3E4145))
                    .frame(maxWidth: .infinity).frame(height: 62)
                    .background(selected ? Color(hex: 0xDFF0C8) : .clear, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(FestivalPressStyle())
                .accessibilityIdentifier("tab.\(item.rawValue)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(5)
        .background(Color(hex: 0xFFF9EE), in: Capsule())
        .overlay(Capsule().stroke(Color(hex: 0xDDCDAE), lineWidth: 1))
        .shadow(color: SankrantiStyle.maroon.opacity(0.14), radius: 9, y: 4)
        .padding(.horizontal, 9).padding(.top, 5).padding(.bottom, 3)
        .background(Cars365Style.canvas.opacity(0.97))
    }
}
