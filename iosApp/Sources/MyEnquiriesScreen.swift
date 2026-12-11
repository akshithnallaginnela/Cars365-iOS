import SwiftUI

struct MyEnquiriesScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var buy: [RequestStatus] = []
    @State private var sell: [RequestStatus] = []
    @State private var loans: [RequestStatus] = []
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            if loading && buy.isEmpty && sell.isEmpty && loans.isEmpty {
                Section { ProgressView("Loading enquiries") }
            }
            if let errorMessage {
                Section { Text(errorMessage).font(.footnote).foregroundStyle(.secondary) }
            }
            if !loading && buy.isEmpty && sell.isEmpty && loans.isEmpty && errorMessage == nil {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "tray").font(.largeTitle)
                        Text("No enquiries yet").font(.headline)
                        Text("Your car and loan requests will appear here.")
                            .font(.subheadline)
                    }
                    .foregroundStyle(Cars365Style.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                }
            }
            if !buy.isEmpty {
                Section("Car enquiries") {
                    ForEach(buy) { RequestStatusRow(request: $0) }
                }
            }
            if !sell.isEmpty {
                Section("Sell requests") {
                    ForEach(sell) { RequestStatusRow(request: $0) }
                }
            }
            if !loans.isEmpty {
                Section("Loan requests") {
                    ForEach(loans) { RequestStatusRow(request: $0) }
                }
            }
        }
        .navigationTitle("My enquiries")
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        guard auth.session != nil else { return }
        loading = true
        defer { loading = false }
        var failures = 0
        do { buy = try await auth.enquiryHistory() } catch { failures += 1 }
        do { sell = try await auth.sellHistory() } catch { failures += 1 }
        do { loans = try await auth.loanHistory() } catch { failures += 1 }
        errorMessage = failures == 0 ? nil : "Some requests could not be loaded. Pull to try again."
    }
}
