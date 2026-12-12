import SwiftUI

struct NotificationDestination: View {
    let route: String
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @State private var car: Car?
    @State private var message: String?
    var body: some View {
        NavigationStack {
            Group {
                if route.hasPrefix("/auctions/"), let id = route.split(separator: "/").last, UUID(uuidString: String(id)) != nil {
                    AuctionDetailScreen(auctionId: String(id), auth: auth, inventory: inventory)
                } else if route.hasPrefix("/cars/") || route.hasPrefix("/inventory/") {
                    if let car { CarDetailScreen(car: car, inventory: inventory, auth: auth) }
                    else if let message { Text(message).padding() }
                    else { ProgressView("Loading vehicle…") }
                } else if route == "buy" {
                    BuyCarsScreen(inventory: inventory)
                        .navigationDestination(for: Car.self) { CarDetailScreen(car: $0, inventory: inventory, auth: auth) }
                } else if route.contains("sell") { SellFlowScreen(auth: auth) }
                else if route.contains("loan") { LoansScreen(auth: auth) }
                else { MyEnquiriesScreen(auth: auth) }
            }
        }
        .task(id: route) {
            guard route.hasPrefix("/cars/") || route.hasPrefix("/inventory/"),
                let id = route.split(separator: "/").last else { return }
            do { car = try await inventory.car(id: String(id)) }
            catch { message = error.localizedDescription }
        }
    }
}
