import SwiftUI

struct MyEnquiriesScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var buy: [RequestStatus] = []
    @State private var sell: [RequestStatus] = []
    @State private var loans: [RequestStatus] = []
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        AndroidForm {
            if loading && buy.isEmpty && sell.isEmpty && loans.isEmpty {
                AndroidSection { ProgressView("Loading enquiries") }
            }
            if let errorMessage {
                AndroidSection { Text(errorMessage).font(Cars365Style.font(12)).foregroundStyle(.secondary) }
            }
            if !loading && buy.isEmpty && sell.isEmpty && loans.isEmpty && errorMessage == nil {
                AndroidSection {
                    VStack(spacing: 8) {
                        Image(systemName: "tray").font(.largeTitle)
                        Text("No enquiries yet").font(Cars365Style.font(16, .semibold))
                        Text("Your car and loan requests will appear here.")
                            .font(Cars365Style.font(14))
                    }
                    .foregroundStyle(Cars365Style.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                }
            }
            if !buy.isEmpty {
                AndroidSection("Car enquiries") {
                    ForEach(buy) { RequestStatusRow(request: $0) }
                }
            }
            if !sell.isEmpty {
                AndroidSection("Sell requests") {
                    ForEach(sell) { RequestStatusRow(request: $0) }
                }
            }
            if !loans.isEmpty {
                AndroidSection("Loan requests") {
                    ForEach(loans) { RequestStatusRow(request: $0) }
                }
            }
        }
        .androidPageTitle("My enquiries")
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
