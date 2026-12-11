import Foundation
import SwiftUI

struct SellScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var showingSignIn = false
    @State private var ownerName = ""
    @State private var registrationNumber = ""
    @State private var brand = ""
    @State private var model = ""
    @State private var year = ""
    @State private var city = ""
    @State private var busy = false
    @State private var requestId: String?
    @State private var errorMessage: String?
    @State private var clientSubmissionId = UUID().uuidString
    @State private var history: [RequestStatus] = []
    @State private var historyError: String?

    private var validYear: Int? {
        guard let value = Int(year), value >= 1980,
              value <= Calendar.current.component(.year, from: Date()) + 1 else { return nil }
        return value
    }

    private var canSubmit: Bool {
        !busy && !ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && registrationNumber.trimmingCharacters(in: .whitespacesAndNewlines).count >= 6
            && !brand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && validYear != nil
            && !city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Group {
            if auth.session == nil {
                VStack(spacing: 18) {
                    Image(systemName: "tag")
                        .font(.system(size: 48, weight: .ultraLight))
                        .foregroundStyle(Cars365Style.green)
                    Text("Sell your car").font(.title2.bold())
                    Text("Sign in to send your car details to CARS 365.")
                        .foregroundStyle(Cars365Style.secondary)
                        .multilineTextAlignment(.center)
                    Button("Sign in") { showingSignIn = true }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Cars365Style.green, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(28)
            } else {
                Form {
                    Section {
                        Text("Tell us about your car. CARS 365 will review your request and contact you about the next steps.")
                            .foregroundStyle(Cars365Style.secondary)
                    }
                    if let requestId {
                        Section {
                            Label("Sell request sent", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(Cars365Style.green)
                            Text("Reference: \(requestId)")
                                .font(.footnote)
                                .textSelection(.enabled)
                        }
                    } else {
                        Section("Owner") {
                            TextField("Full name", text: $ownerName)
                                .textContentType(.name)
                                .onChange(of: ownerName) { _ in newRequest() }
                            TextField("City", text: $city)
                                .textContentType(.addressCity)
                                .onChange(of: city) { _ in newRequest() }
                        }
                        .disabled(busy)
                        Section("Vehicle") {
                            TextField("Registration number", text: $registrationNumber)
                                .textInputAutocapitalization(.characters)
                                .onChange(of: registrationNumber) { _ in newRequest() }
                            TextField("Brand", text: $brand)
                                .onChange(of: brand) { _ in newRequest() }
                            TextField("Model", text: $model)
                                .onChange(of: model) { _ in newRequest() }
                            TextField("Year", text: $year)
                                .keyboardType(.numberPad)
                                .onChange(of: year) {
                                    year = String($0.filter(\.isNumber).prefix(4))
                                    newRequest()
                                }
                        }
                        .disabled(busy)
                        if let errorMessage {
                            Section { Text(errorMessage).foregroundStyle(.red) }
                        }
                        Section {
                            Button {
                                guard let validYear else { return }
                                Task {
                                    busy = true
                                    defer { busy = false }
                                    do {
                                        requestId = try await auth.submitSell(form: SellForm(
                                            ownerName: ownerName.trimmingCharacters(in: .whitespacesAndNewlines),
                                            registrationNumber: registrationNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
                                            brand: brand.trimmingCharacters(in: .whitespacesAndNewlines),
                                            model: model.trimmingCharacters(in: .whitespacesAndNewlines),
                                            year: validYear,
                                            city: city.trimmingCharacters(in: .whitespacesAndNewlines)),
                                            clientSubmissionId: clientSubmissionId)
                                        errorMessage = nil
                                        await loadHistory()
                                    } catch { errorMessage = error.localizedDescription }
                                }
                            } label: {
                                HStack {
                                    Spacer()
                                    if busy { ProgressView().padding(.trailing, 8) }
                                    Text("Send sell request").fontWeight(.semibold)
                                    Spacer()
                                }
                            }
                            .disabled(!canSubmit)
                        }
                    }
                    if !history.isEmpty {
                        Section("Your sell requests") {
                            ForEach(history) { request in RequestStatusRow(request: request) }
                        }
                    }
                    if let historyError {
                        Section { Text(historyError).font(.footnote).foregroundStyle(.secondary) }
                    }
                }
                .refreshable { await loadHistory() }
            }
        }
        .navigationTitle("Sell")
        .sheet(isPresented: $showingSignIn) {
            SignInScreen(auth: auth) { showingSignIn = false }
        }
        .onAppear { fillFromAccount() }
        .onChange(of: auth.customer?.id) { _ in
            ownerName = auth.customer?.name ?? ""
            city = auth.customer?.city ?? ""
            registrationNumber = ""
            brand = ""
            model = ""
            year = ""
            requestId = nil
            errorMessage = nil
            clientSubmissionId = UUID().uuidString
            history = []
            historyError = nil
        }
        .task(id: auth.customer?.id) { await loadHistory() }
    }

    private func newRequest() {
        if !busy { clientSubmissionId = UUID().uuidString }
    }

    private func fillFromAccount() {
        if ownerName.isEmpty { ownerName = auth.customer?.name ?? "" }
        if city.isEmpty { city = auth.customer?.city ?? "" }
    }

    private func loadHistory() async {
        guard auth.session != nil else { return }
        do {
            history = try await auth.sellHistory()
            historyError = nil
        } catch { historyError = "Sell request history is unavailable. Pull to try again." }
    }
}
