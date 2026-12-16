import Foundation

struct Auction: Decodable, Identifiable {
    let id: String
    let carId: String
    let carName: String
    let year: Int
    let price: Int
    let endsAt: String
    let advancePaise: Int
    let carAdvancePaise: Int
    let bookingFeePaise: Int
    let gstPaise: Int
    let startsAt: String?
    let reservedUntil: String?
    let soldAt: String?
    let imageUrl: String?
    let fuelType: String?
    let transmission: String?
    let mileageKm: Int?
    let bodyType: String?
    let status: String
    var paymentUnavailableReason: String? {
        guard let end = AppDate.parse(endsAt) else { return "Refresh this auction to check its closing time." }
        if end <= Date() { return "This auction has ended." }
        if let startsAt {
            guard let start = AppDate.parse(startsAt) else { return "Refresh this auction to check its opening time." }
            if start > Date() { return "Payment opens when this auction starts." }
        }
        guard ["active", "reserved"].contains(status) else {
            return status == "booked" ? "This car has already been booked." : "This auction is not open for payment."
        }
        return nil
    }
    var isOpen: Bool { paymentUnavailableReason == nil }
}
enum AppDate {
    static func parse(_ text: String) -> Date? {
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return format.date(from: text) ?? ISO8601DateFormatter().date(from: text)
    }
}
struct AuctionList: Decodable { let auctions: [Auction] }
struct AuctionCheckout: Codable {
    let bookingId: String
    let orderId: String
    let keyId: String
    let amountPaise: Int
    let bookingFeePaise: Int
    let gstPaise: Int
    let carAdvancePaise: Int
    let currency: String
    func matches(_ auction: Auction, live: Bool) -> Bool {
        currency == "INR" && keyId.hasPrefix(live ? "rzp_live_" : "rzp_test_")
            && !bookingId.isEmpty && !orderId.isEmpty
            && amountPaise == auction.advancePaise && bookingFeePaise == auction.bookingFeePaise
            && gstPaise == auction.gstPaise && carAdvancePaise == auction.carAdvancePaise
            && amountPaise == carAdvancePaise + bookingFeePaise + gstPaise
            && [5_000, 118_000, 500_000].contains(amountPaise)
    }
}
struct AuctionBooking: Decodable, Identifiable {
    let id: String
    let auctionId: String
    let carName: String
    let price: Int
    let advancePaid: Double
    let bookingFeePaid: Double?
    let gstPaid: Double?
    let paymentTotalPaid: Double?
    let transactionId: String
    let payerName: String?
    let customerName: String?
    let bookedAt: String
    let status: String
    var confirmed: Bool { status == "paid" && !transactionId.isEmpty }
}
struct AuctionBookingList: Decodable { let bookings: [AuctionBooking] }

func rupees(_ value: Double) -> String {
    value.formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))
}
