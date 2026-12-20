import Combine
import Foundation
import Security

struct Customer: Codable {
    let id: String?
    let phone: String?
    var name: String?
    var email: String?
    var city: String?
    var profileComplete: Bool?
}

struct StoredSession: Codable {
    let accessToken: String
    let refreshToken: String
    var customer: Customer
}

struct OtpChallenge: Decodable {
    let challengeId: String
    let resendAfterSeconds: Int?
}

enum AuthError: LocalizedError {
    case unauthorized
    case server(String)
    case invalidResponse
    case secureStorage

    var errorDescription: String? {
        switch self {
        case .unauthorized: return "Your session expired. Please sign in again."
        case .server(let message): return message
        case .invalidResponse: return "The account service returned an invalid response. Please try again."
        case .secureStorage: return "Sign-in could not be saved securely. Please request a new code."
        }
    }
}

private struct AuthEnvelope<Payload: Decodable>: Decodable {
    let ok: Bool?
    let data: Payload?
    let error: String?
}

private struct ErrorBody: Decodable { let error: String? }
private struct FavoritesPayload: Decodable { let carIds: [String] }
private struct DeletionStatus: Decodable { let status: String? }
private struct ConsentWithdrawalBody: Encodable { let purpose = "loan_share"; let action = "withdraw" }
private struct ConsentWithdrawalReceipt: Decodable { let purpose: String?; let status: String? }

private struct OtpSendBody: Encodable { let phone: String }
private struct OtpResendBody: Encodable { let challengeId: String }
private struct OtpVerifyBody: Encodable { let challengeId: String; let code: String }
private struct RefreshBody: Encodable { let refreshToken: String }
private struct LogoutBody: Encodable { let refreshToken: String; let notificationToken: String? }
private struct ProfilePatch: Encodable { let name: String; let email: String; let city: String }
private struct EnquiryBody: Encodable { let idempotencyKey: String; let carId: String; let message: String }
private struct EnquiryReceipt: Decodable { let enquiryId: String? }
private struct LoanRequestBody: Encodable {
    let idempotencyKey: String
    let applicantName: String
    let contactPhone: String
    let purpose: String
    let consentText: String
    let consentVersion: String
}
private struct LoanReceipt: Decodable { let id: String? }
struct SellForm {
    let ownerName: String
    let registrationNumber: String
    let brand: String
    let model: String
    let year: Int
    let city: String
}
private struct SellCreateBody: Encodable {
    let clientSubmissionId: String
    let ownerName: String
    let rcNumber: String
    let registrationNumber: String
    let brand: String
    let model: String
    let year: Int
    let city: String
}
private struct SellSubmitBody: Encodable { let source = "ios-sell" }
private struct SellReceipt: Decodable {
    let id: String?
    let requestId: String?
    let status: String?
    let message: String?
}
struct RequestStatus: Identifiable {
    let id: String
    let title: String
    let status: String
}
private struct SellHistoryPayload: Decodable { let submissions: [SellHistoryEntry]? }
private struct SellHistoryEntry: Decodable {
    let id: String?
    let carName: String?
    let status: String?
}
private struct LoanHistoryPayload: Decodable { let loanRequests: [LoanHistoryEntry]? }
private struct LoanHistoryEntry: Decodable {
    let id: String?
    let carName: String?
    let status: String?
}
private struct EnquiriesPayload: Decodable { let enquiries: [EnquiryHistoryEntry]? }
private struct EnquiryHistoryEntry: Decodable {
    let id: String?
    let message: String?
    let status: String?
}

enum LoanConsent {
    static let version = "cars365-loan-callback-v6"
    static let text = "I am 18 or older. I agree that CARS 365 (Markandeya Car Bazar) may share my name and mobile number with banks and NBFCs that finance vehicle purchases, only for this loan callback request, and that the bank or NBFC may call me on this number about vehicle-loan options. I have read the Privacy Policy and can withdraw this consent at any time."
}

private struct AuthAPI {
    private func request<Payload: Decodable>(
        _ path: String, method: String = "GET", body: Data? = nil, token: String? = nil
    ) async throws -> Payload {
        let url = APIConfiguration.baseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await Cars365URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        if http.statusCode == 401 { throw AuthError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data).error)
                ?? "The account service is unavailable. Please try again."
            throw AuthError.server(message)
        }
        guard let envelope = try? JSONDecoder().decode(AuthEnvelope<Payload>.self, from: data),
              envelope.ok == true, let payload = envelope.data else { throw AuthError.invalidResponse }
        return payload
    }

    func send(phone: String) async throws -> OtpChallenge {
        try await request("api/v1/auth/otp/send", method: "POST",
            body: JSONEncoder().encode(OtpSendBody(phone: phone)))
    }

    func resend(challengeId: String) async throws -> OtpChallenge {
        try await request("api/v1/auth/otp/resend", method: "POST",
            body: JSONEncoder().encode(OtpResendBody(challengeId: challengeId)))
    }

    func verify(challengeId: String, code: String) async throws -> StoredSession {
        try await request("api/v1/auth/otp/verify", method: "POST",
            body: JSONEncoder().encode(OtpVerifyBody(challengeId: challengeId, code: code)))
    }

    func refresh(token: String) async throws -> StoredSession {
        try await request("api/v1/auth/refresh", method: "POST",
            body: JSONEncoder().encode(RefreshBody(refreshToken: token)))
    }

    func profile(token: String) async throws -> Customer {
        try await request("api/v1/me", token: token)
    }

    func favorites(token: String) async throws -> [String] {
        let payload: FavoritesPayload = try await request("api/v1/me/favorites", token: token)
        return payload.carIds
    }

    func setFavorite(carId: String, saved: Bool, token: String) async throws {
        let encodedId = carId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? carId
        let url = APIConfiguration.baseURL.appendingPathComponent("api/v1/me/favorites/\(encodedId)")
        var request = URLRequest(url: url)
        request.httpMethod = saved ? "PUT" : "DELETE"
        request.timeoutInterval = 20
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (_, response) = try await Cars365URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        if http.statusCode == 401 { throw AuthError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            throw AuthError.server("Saved cars could not be updated. Please try again.")
        }
    }

    func saveProfile(token: String, name: String, email: String, city: String) async throws -> Customer {
        try await request("api/v1/me", method: "PATCH",
            body: JSONEncoder().encode(ProfilePatch(name: name, email: email, city: city)), token: token)
    }

    func requestDeletion(token: String) async throws {
        let _: DeletionStatus = try await request("api/v1/me/deletion-requests", method: "POST", token: token)
    }

    func withdrawLoanConsent(token: String) async throws {
        let _: ConsentWithdrawalReceipt = try await request("api/v1/me/consents", method: "POST",
            body: JSONEncoder().encode(ConsentWithdrawalBody()), token: token)
    }

    func createEnquiry(token: String, carId: String, message: String, idempotencyKey: String) async throws {
        let _: EnquiryReceipt = try await request("api/v1/enquiries", method: "POST",
            body: JSONEncoder().encode(EnquiryBody(idempotencyKey: idempotencyKey,
                carId: carId, message: message)), token: token)
    }

    func requestLoan(token: String, name: String, phone: String, idempotencyKey: String) async throws -> String {
        let receipt: LoanReceipt = try await request("api/v1/loan-requests", method: "POST",
            body: JSONEncoder().encode(LoanRequestBody(idempotencyKey: idempotencyKey,
                applicantName: name, contactPhone: phone, purpose: "loan_eligibility",
                consentText: LoanConsent.text, consentVersion: LoanConsent.version)), token: token)
        guard let id = receipt.id, !id.isEmpty else { throw AuthError.invalidResponse }
        return id
    }

    func submitSell(token: String, form: SellForm, clientSubmissionId: String) async throws -> String {
        let created: SellReceipt = try await request("api/v1/sell-submissions", method: "POST",
            body: JSONEncoder().encode(SellCreateBody(clientSubmissionId: clientSubmissionId,
                ownerName: form.ownerName, rcNumber: form.registrationNumber,
                registrationNumber: form.registrationNumber, brand: form.brand,
                model: form.model, year: form.year, city: form.city)), token: token)
        guard let id = created.id, !id.isEmpty else { throw AuthError.invalidResponse }
        if created.status?.lowercased() != "draft" { return created.requestId ?? id }
        let encodedId = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
        let submitted: SellReceipt = try await request("api/v1/sell-submissions/\(encodedId)/submit",
            method: "POST", body: JSONEncoder().encode(SellSubmitBody()), token: token)
        return submitted.requestId ?? submitted.id ?? id
    }

    func sellHistory(token: String) async throws -> [RequestStatus] {
        let payload: SellHistoryPayload = try await request("api/v1/sell-submissions", token: token)
        return (payload.submissions ?? []).compactMap { entry in
            guard let id = entry.id else { return nil }
            return RequestStatus(id: id, title: entry.carName ?? "Sell request",
                status: entry.status ?? "Pending")
        }
    }

    func loanHistory(token: String) async throws -> [RequestStatus] {
        let payload: LoanHistoryPayload = try await request("api/v1/loan-requests", token: token)
        return (payload.loanRequests ?? []).compactMap { entry in
            guard let id = entry.id else { return nil }
            return RequestStatus(id: id, title: entry.carName ?? "Loan callback",
                status: entry.status ?? "Pending")
        }
    }

    func enquiryHistory(token: String) async throws -> [RequestStatus] {
        let payload: EnquiriesPayload = try await request("api/v1/enquiries", token: token)
        return (payload.enquiries ?? []).compactMap { entry in
            guard let id = entry.id else { return nil }
            return RequestStatus(id: id, title: entry.message ?? "Car enquiry",
                status: entry.status ?? "New")
        }
    }

    func logout(refreshToken: String, notificationToken: String? = nil) async {
        let url = APIConfiguration.baseURL.appendingPathComponent("api/v1/auth/logout")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try? JSONEncoder().encode(LogoutBody(refreshToken: refreshToken, notificationToken: notificationToken))
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20
        _ = try? await Cars365URLSession.shared.data(for: request)
    }
}

private enum KeychainSession {
    private static let service = "co.cars365.customer.session"
    private static let account = "customer"

    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    static func load() -> StoredSession? {
        var attributes = query
        attributes[kSecReturnData as String] = true
        attributes[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(attributes as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(StoredSession.self, from: data)
    }

    static func save(_ session: StoredSession) -> Bool {
        guard let data = try? JSONEncoder().encode(session) else { return false }
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecSuccess { return true }
        guard status == errSecItemNotFound else { return false }
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess
    }

    static func delete() { SecItemDelete(query as CFDictionary) }
}

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var session: StoredSession? = KeychainSession.load()
    @Published private(set) var isBusy = false
    @Published private(set) var savedCarIds: Set<String> = []
    @Published var errorMessage: String?
    private let api = AuthAPI()
    private var refreshTask: Task<StoredSession, Error>?
    private var sessionGeneration = UUID()
    private var refreshGeneration = UUID()

    var customer: Customer? { session?.customer }

    func send(phone: String) async throws -> OtpChallenge {
        try await api.send(phone: phone)
    }

    func resend(challengeId: String) async throws -> OtpChallenge {
        try await api.resend(challengeId: challengeId)
    }

    func verify(challengeId: String, code: String) async throws {
        let signedIn = try await api.verify(challengeId: challengeId, code: code)
        guard KeychainSession.save(signedIn) else { throw AuthError.secureStorage }
        session = signedIn
        sessionGeneration = UUID()
        errorMessage = nil
        await loadFavorites()
    }

    private func renewedSession() async throws -> StoredSession {
        if let refreshTask { return try await refreshTask.value }
        guard let refreshToken = session?.refreshToken else { throw AuthError.unauthorized }
        let task = Task { try await api.refresh(token: refreshToken) }
        let generation = UUID()
        refreshGeneration = generation
        refreshTask = task
        defer { if refreshGeneration == generation { refreshTask = nil } }
        let renewed = try await task.value
        guard session?.refreshToken == refreshToken else { throw AuthError.unauthorized }
        guard KeychainSession.save(renewed) else {
            signOut()
            throw AuthError.secureStorage
        }
        session = renewed
        return renewed
    }

    private func withSession<Payload>(_ operation: (String) async throws -> Payload) async throws -> Payload {
        guard let token = session?.accessToken else { throw AuthError.unauthorized }
        let generation = sessionGeneration
        do {
            let result = try await operation(token)
            guard sessionGeneration == generation, session != nil else { throw AuthError.unauthorized }
            return result
        }
        catch AuthError.unauthorized {
            guard sessionGeneration == generation, session != nil else { throw AuthError.unauthorized }
            do {
                let renewed = try await renewedSession()
                let result = try await operation(renewed.accessToken)
                guard sessionGeneration == generation else { throw AuthError.unauthorized }
                return result
            } catch AuthError.unauthorized {
                if sessionGeneration == generation { signOut() }
                throw AuthError.unauthorized
            }
        }
    }

    func apiRequest<Payload: Decodable>(_ path: String, method: String = "GET",
        body: Data? = nil, contentType: String = "application/json",
        headers: [String: String] = [:]) async throws -> Payload {
        try await withSession { token in
            try await MobileAPI.request(path, method: method, body: body,
                token: token, contentType: contentType, headers: headers)
        }
    }

    func loadProfile() async {
        guard session != nil, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let profile = try await withSession { try await api.profile(token: $0) }
            if var current = session {
                current.customer = profile
                guard KeychainSession.save(current) else { throw AuthError.secureStorage }
                session = current
            }
            errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }

    func loadFavorites() async {
        guard session != nil else { return }
        do {
            savedCarIds = Set(try await withSession { try await api.favorites(token: $0) })
        } catch { errorMessage = error.localizedDescription }
    }

    func toggleFavorite(carId: String) async {
        guard session != nil else { errorMessage = "Sign in to save cars."; return }
        let shouldSave = !savedCarIds.contains(carId)
        do {
            try await withSession { try await api.setFavorite(carId: carId, saved: shouldSave, token: $0) }
            if shouldSave { savedCarIds.insert(carId) } else { savedCarIds.remove(carId) }
            errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }

    func requestAccountDeletion() async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            await PushNotifications.shared.unregister(auth: self)
            try await withSession { try await api.requestDeletion(token: $0) }
            signOut()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func withdrawLoanConsent() async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            try await withSession { try await api.withdrawLoanConsent(token: $0) }
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func createEnquiry(carId: String, message: String, idempotencyKey: String) async throws {
        try await withSession {
            try await api.createEnquiry(token: $0, carId: carId, message: message,
                idempotencyKey: idempotencyKey)
        }
    }

    func requestLoan(name: String, phone: String, idempotencyKey: String) async throws -> String {
        try await withSession {
            try await api.requestLoan(token: $0, name: name, phone: phone,
                idempotencyKey: idempotencyKey)
        }
    }

    func submitSell(form: SellForm, clientSubmissionId: String) async throws -> String {
        try await withSession {
            try await api.submitSell(token: $0, form: form,
                clientSubmissionId: clientSubmissionId)
        }
    }

    func sellHistory() async throws -> [RequestStatus] {
        try await withSession { try await api.sellHistory(token: $0) }
    }

    func loanHistory() async throws -> [RequestStatus] {
        try await withSession { try await api.loanHistory(token: $0) }
    }

    func enquiryHistory() async throws -> [RequestStatus] {
        try await withSession { try await api.enquiryHistory(token: $0) }
    }

    func saveProfile(name: String, email: String, city: String) async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            let profile = try await withSession {
                try await api.saveProfile(token: $0, name: name, email: email, city: city)
            }
            if var current = session {
                current.customer = profile
                guard KeychainSession.save(current) else { throw AuthError.secureStorage }
                session = current
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func signOut() {
        sessionGeneration = UUID()
        refreshGeneration = UUID()
        refreshTask?.cancel()
        refreshTask = nil
        KeychainSession.delete()
        session = nil
        savedCarIds = []
        errorMessage = nil
    }

    func logout() async {
        let notificationToken = PushNotifications.shared.token
        await PushNotifications.shared.unregister(auth: self)
        let refreshToken = session?.refreshToken
        signOut()
        if let refreshToken { await api.logout(refreshToken: refreshToken, notificationToken: notificationToken) }
    }
}
