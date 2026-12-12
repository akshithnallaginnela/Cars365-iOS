import Foundation
import SwiftUI

struct LoansScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var showingSignIn = false
    @State private var name = ""
    @State private var phone = ""
    @State private var agreed = false
    @State private var busy = false
    @State private var requestId: String?
    @State private var errorMessage: String?
    @State private var idempotencyKey = UUID().uuidString
    @State private var history: [RequestStatus] = []
    @State private var historyError: String?
    @State private var confirmingConsentWithdrawal = false
    @State private var consentWithdrawalMessage: String?

    private var validPhone: Bool {
        phone.count == 10 && phone.first.map { "6789".contains($0) } == true
    }

    private var normalizedName: String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    var body: some View {
        Group {
            if auth.session == nil {
                VStack(spacing: 18) {
                    Image(systemName: "banknote")
                        .font(.system(size: 48, weight: .ultraLight))
                        .foregroundStyle(Cars365Style.green)
                    Text("Car loan callback").font(.title2.bold())
                    Text("Sign in to request a call about vehicle-loan options.")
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
                        Text("Request a free callback about car-loan options. A bank or NBFC may contact you after you agree below.")
                            .foregroundStyle(Cars365Style.secondary)
                    }
                    if let requestId {
                        Section {
                            Label("Callback requested", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(Cars365Style.green)
                            Text("Reference: \(requestId)")
                                .font(.footnote)
                                .textSelection(.enabled)
                        }
                    } else {
                        Section("Your details") {
                            TextField("Full name", text: $name)
                                .textContentType(.name)
                                .onChange(of: name) { _ in idempotencyKey = UUID().uuidString }
                            TextField("10-digit mobile number", text: $phone)
                                .keyboardType(.phonePad)
                                .textContentType(.telephoneNumber)
                                .onChange(of: phone) {
                                    phone = String($0.filter(\.isNumber).prefix(10))
                                    idempotencyKey = UUID().uuidString
                                }
                        }
                        .disabled(busy)
                        Section("Consent") {
                            Toggle(isOn: $agreed) {
                                Text(LocalizedStringKey(LoanConsent.text))
                                    .font(.footnote)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Link("Read Privacy Policy", destination: URL(string: "https://cars365.co/privacy/")!)
                                .font(.footnote.weight(.semibold))
                        }
                        .disabled(busy)
                        if let errorMessage {
                            Section { Text(errorMessage).foregroundStyle(.red) }
                        }
                        Section {
                            Button {
                                Task {
                                    busy = true
                                    defer { busy = false }
                                    do {
                                        requestId = try await auth.requestLoan(name: normalizedName,
                                            phone: phone, idempotencyKey: idempotencyKey)
                                        errorMessage = nil
                                        await loadHistory()
                                    } catch { errorMessage = error.localizedDescription }
                                }
                            } label: {
                                HStack {
                                    Spacer()
                                    if busy { ProgressView().padding(.trailing, 8) }
                                    Text("Request a callback").fontWeight(.semibold)
                                    Spacer()
                                }
                            }
                            .disabled(busy || normalizedName.count < 2 || !validPhone || !agreed)
                        }
                    }
                    if !history.isEmpty {
                        Section("Your loan requests") {
                            ForEach(history) { request in RequestStatusRow(request: request) }
                        }
                        Section("Consent") {
                            Text("Withdrawing closes your loan requests and stops future sharing of their contact details with lender partners.")
                                .font(.footnote)
                                .foregroundStyle(Cars365Style.secondary)
                            Button("Withdraw loan-sharing consent", role: .destructive) {
                                confirmingConsentWithdrawal = true
                            }
                            .disabled(busy || auth.isBusy)
                        }
                    }
                    if let consentWithdrawalMessage {
                        Section { Text(consentWithdrawalMessage).foregroundStyle(Cars365Style.green) }
                    }
                    if let historyError {
                        Section { Text(historyError).font(.footnote).foregroundStyle(.secondary) }
                    }
                }
                .refreshable { await loadHistory() }
            }
        }
        .navigationTitle("Loans")
        .sheet(isPresented: $showingSignIn) {
            SignInScreen(auth: auth) { showingSignIn = false }
        }
        .confirmationDialog("Withdraw loan-sharing consent?", isPresented: $confirmingConsentWithdrawal,
            titleVisibility: .visible) {
            Button("Withdraw consent", role: .destructive) {
                Task {
                    if await auth.withdrawLoanConsent() {
                        consentWithdrawalMessage = "Consent withdrawn. Loan requests are closed and contact details have been removed."
                        await loadHistory()
                    } else {
                        consentWithdrawalMessage = auth.errorMessage ?? "Consent could not be withdrawn. Please try again."
                    }
                }
            }
            Button("Keep consent", role: .cancel) { }
        } message: {
            Text("This action closes your existing loan requests and removes their contact details from active follow-up.")
        }
        .onAppear { fillFromAccount() }
        .onChange(of: auth.customer?.id) { _ in
            name = auth.customer?.name ?? ""
            phone = normalizedAccountPhone(auth.customer?.phone)
            agreed = false
            requestId = nil
            errorMessage = nil
            idempotencyKey = UUID().uuidString
            history = []
            historyError = nil
        }
        .task(id: auth.customer?.id) { await loadHistory() }
    }

    private func fillFromAccount() {
        guard let customer = auth.customer else { return }
        if name.isEmpty { name = customer.name ?? "" }
        if phone.isEmpty { phone = normalizedAccountPhone(customer.phone) }
    }

    private func normalizedAccountPhone(_ raw: String?) -> String {
        let digits = (raw ?? "").filter(\.isNumber)
        if digits.count == 12 && digits.hasPrefix("91") { return String(digits.suffix(10)) }
        return digits
    }

    private func loadHistory() async {
        guard auth.session != nil else { return }
        do {
            history = try await auth.loanHistory()
            historyError = nil
        } catch { historyError = "Loan request history is unavailable. Pull to try again." }
    }
}
