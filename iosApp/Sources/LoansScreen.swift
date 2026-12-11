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
                        Section("Consent") {
                            Toggle(isOn: $agreed) {
                                Text(LoanConsent.text)
                                    .font(.footnote)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Link("Read Privacy Policy", destination: URL(string: "https://cars365.co/privacy/")!)
                                .font(.footnote.weight(.semibold))
                        }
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
                }
            }
        }
        .navigationTitle("Loans")
        .sheet(isPresented: $showingSignIn) {
            SignInScreen(auth: auth) { showingSignIn = false }
        }
        .onAppear { fillFromAccount() }
        .onChange(of: auth.customer?.id) { _ in
            name = auth.customer?.name ?? ""
            phone = normalizedAccountPhone(auth.customer?.phone)
            agreed = false
            requestId = nil
            errorMessage = nil
            idempotencyKey = UUID().uuidString
        }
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
}
