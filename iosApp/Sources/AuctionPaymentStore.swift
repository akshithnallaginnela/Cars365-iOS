import Combine
import SwiftUI
import UIKit
import Razorpay

struct PendingAuctionCheckout: Codable {
    let customerId: String
    let auctionId: String
    let checkout: AuctionCheckout
}

@MainActor
final class AuctionPaymentStore: NSObject, ObservableObject, RazorpayPaymentCompletionProtocolWithData {
    @Published var busy = false
    @Published var message: String?
    @Published var booking: AuctionBooking?
    @Published var presentingCheckout = false
    private var sdk: RazorpayCheckout?
    private weak var auth: AuthStore?
    private var pending: PendingAuctionCheckout?
    private let storageKey = "auction.pendingCheckout"
    private var operationId = UUID()
    var canCheckStatus: Bool { pending != nil }

    func recover(auth: AuthStore) {
        self.auth = auth
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode(PendingAuctionCheckout.self, from: data),
              saved.customerId == auth.customer?.id else { pending = nil; message = nil; return }
        pending = saved
        message = "An earlier checkout needs a status check. Check My bookings before paying again."
    }

    func start(auction: Auction, payerName: String, auth: AuthStore) async {
        guard !busy, !presentingCheckout, let customerId = auth.customer?.id else { return }
        guard auction.isOpen else { message = auction.paymentUnavailableReason; return }
        let name = payerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (2...100).contains(name.count) else { message = "Enter the payer name, 2 to 100 letters."; return }
        self.auth = auth
        let operation = UUID()
        operationId = operation
        busy = true
        message = nil
        booking = nil
        defer { busy = false }
        do {
            let checkout: AuctionCheckout = try await auth.apiRequest("api/v1/auctions/\(auction.id)/checkout",
                method: "POST", body: MobileAPI.body(["payerName": name, "pricingVersion": 2,
                    "expectedAmountPaise": auction.advancePaise]))
            guard operationId == operation, auth.customer?.id == customerId else { throw AuthError.unauthorized }
            let live = !APIConfiguration.isTesting
            guard checkout.matches(auction, live: live) else {
                throw AuthError.server("The checkout amount changed. Review this auction again before paying.")
            }
            let next = PendingAuctionCheckout(customerId: customerId, auctionId: auction.id, checkout: checkout)
            let saved = try JSONEncoder().encode(next)
            UserDefaults.standard.set(saved, forKey: storageKey)
            pending = next
            presentingCheckout = true
        } catch { message = error.localizedDescription }
    }

    func open(on controller: UIViewController) {
        guard let pending, let auth, auth.customer?.id == pending.customerId, sdk == nil else { return }
        sdk = RazorpayCheckout.initWithKey(pending.checkout.keyId, andDelegateWithData: self)
        let options: [String: Any] = ["name": "CARS 365", "order_id": pending.checkout.orderId,
            "amount": pending.checkout.amountPaise, "currency": "INR",
            "description": "Auction booking",
            "prefill": ["contact": auth.customer?.phone ?? "", "name": auth.customer?.name ?? ""],
            "theme": ["color": "#1A8B4B"]]
        sdk?.open(options, displayController: controller)
    }

    nonisolated func onPaymentSuccess(_ payment_id: String, andData response: [AnyHashable: Any]?) {
        let signature = response?["razorpay_signature"] as? String
        let orderId = response?["razorpay_order_id"] as? String
        Task { @MainActor in handleSuccess(paymentId: payment_id, signature: signature, orderId: orderId) }
    }

    private func handleSuccess(paymentId: String, signature: String?, orderId: String?) {
        presentingCheckout = false
        sdk = nil
        guard let pending, let auth, auth.customer?.id == pending.customerId else { return }
        guard let signature, orderId == pending.checkout.orderId else {
            Task { await checkStatus() }
            return
        }
        busy = true
        Task {
            defer { busy = false }
            do {
                let confirmed: AuctionBooking = try await auth.apiRequest("api/v1/auctions/verify",
                    method: "POST", body: MobileAPI.body(["bookingId": pending.checkout.bookingId,
                        "orderId": pending.checkout.orderId, "paymentId": paymentId, "signature": signature]))
                guard auth.customer?.id == pending.customerId else { return }
                if confirmed.confirmed { complete(confirmed) } else { await checkStatus() }
            } catch { await checkStatus() }
        }
    }

    nonisolated func onPaymentError(_ code: Int32, description str: String, andData response: [AnyHashable: Any]?) {
        Task { @MainActor in
            presentingCheckout = false
            sdk = nil
            await cancel()
        }
    }

    func cancel() async {
        guard let pending, let auth, auth.customer?.id == pending.customerId else { return }
        busy = true
        defer { busy = false }
        do {
            let receipt: MobileAPI.Receipt = try await auth.apiRequest("api/v1/auctions/\(pending.auctionId)/checkout/cancel",
                method: "POST", body: MobileAPI.body(["bookingId": pending.checkout.bookingId]))
            guard auth.customer?.id == pending.customerId else { return }
            if receipt.status == "cancelled" {
                self.pending = nil
                UserDefaults.standard.removeObject(forKey: storageKey)
                message = "Payment was not completed. The car hold clears after one minute if the auction is still open."
            } else { await checkStatus() }
        } catch { await checkStatus() }
    }

    func checkStatus() async {
        guard let pending, let auth, auth.customer?.id == pending.customerId else { return }
        busy = true
        defer { busy = false }
        do {
            let result: AuctionBookingList = try await auth.apiRequest("api/v1/me/auction-bookings")
            guard auth.customer?.id == pending.customerId else { return }
            if let found = result.bookings.first(where: { $0.id == pending.checkout.bookingId }), found.confirmed {
                complete(found)
            } else {
                message = "Booking is not confirmed yet. If money was debited, do not pay again. Contact CARS 365 with booking ID \(pending.checkout.bookingId)."
            }
        } catch { message = "Payment status could not be checked. Do not pay again if money was debited. Check My bookings when online." }
    }

    private func complete(_ value: AuctionBooking) {
        booking = value
        message = nil
        pending = nil
        UserDefaults.standard.removeObject(forKey: storageKey)
    }
}

struct NativeAuctionCheckout: UIViewControllerRepresentable {
    @ObservedObject var payment: AuctionPaymentStore
    func makeUIViewController(context: Context) -> CheckoutHost { CheckoutHost(payment: payment) }
    func updateUIViewController(_ controller: CheckoutHost, context: Context) { }
    final class CheckoutHost: UIViewController {
        let payment: AuctionPaymentStore
        private var opened = false
        init(payment: AuctionPaymentStore) { self.payment = payment; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            if !opened { opened = true; payment.open(on: self) }
        }
    }
}
