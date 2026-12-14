import SwiftUI

struct SavedCarsScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @State private var resolvedCars: [Car] = []
    @State private var loading = false

    private var idsKey: String { auth.savedCarIds.sorted().joined(separator: "|") }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                if loading && resolvedCars.isEmpty {
                    ProgressView("Loading saved cars…")
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else if resolvedCars.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "heart").font(.largeTitle).foregroundStyle(Cars365Style.green)
                        Text("No saved cars yet").font(Cars365Style.font(16, .semibold))
                        Text("Save a car from its detail screen to find it here.")
                            .font(Cars365Style.font(14)).foregroundStyle(Cars365Style.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    ForEach(resolvedCars) { car in
                        NavigationLink {
                            CarDetailScreen(car: car, inventory: inventory, auth: auth)
                        } label: { CarRow(car: car) }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
        }
        .androidPageTitle("Saved cars")
        .task { await auth.loadFavorites() }
        .task(id: idsKey) {
            loading = true
            defer { loading = false }
            var found: [Car] = []
            for id in auth.savedCarIds.sorted() {
                if let cached = inventory.cars.first(where: { $0.id == id }) {
                    found.append(cached)
                } else if let fetched = try? await inventory.car(id: id) {
                    found.append(fetched)
                }
            }
            resolvedCars = found
        }
    }
}

struct DeleteAccountScreen: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var auth: AuthStore
    @State private var confirming = false
    @State private var requested = false

    private let explanation = "This signs you out and requests permanent removal of your profile, saved cars, location and submitted app records. Private media will be removed. Some records already shared with staff or lenders may need separate removal. This action cannot be undone after processing starts."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(explanation)
                    .font(Cars365Style.font(16))
                    .foregroundStyle(Cars365Style.ink)
                if let error = auth.errorMessage {
                    Text(error).font(Cars365Style.font(12)).foregroundStyle(.red)
                }
                if requested {
                    Label("Deletion requested. Your account is closed for further activity. Data removal is being processed.",
                        systemImage: "checkmark.circle")
                        .foregroundStyle(Cars365Style.green)
                    Button("Done") { dismiss() }
                } else {
                    Button("Delete account", role: .destructive) { confirming = true }
                        .disabled(auth.isBusy)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .androidPageTitle("Delete account")
        .confirmationDialog("Delete your CARS 365 account?", isPresented: $confirming) {
            Button("Delete account", role: .destructive) {
                Task { requested = await auth.requestAccountDeletion() }
            }
        } message: { Text(explanation) }
    }
}
