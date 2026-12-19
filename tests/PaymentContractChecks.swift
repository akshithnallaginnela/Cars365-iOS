import Foundation

@main
enum PaymentContractChecks {
    static func main() throws {
        let json = """
        {"id":"00000000-0000-4000-8000-000000000001","carId":"00000000-0000-4000-8000-000000000002",
         "carName":"Contract fixture","year":2020,"price":450000,"endsAt":"2099-01-01T00:00:00Z",
         "advancePaise":118000,"carAdvancePaise":0,"bookingFeePaise":100000,"gstPaise":18000,"status":"active"}
        """
        let auction = try JSONDecoder().decode(Auction.self, from: Data(json.utf8))
        func checkout(amount: Int = 118000, gst: Int = 18000, fee: Int = 100000,
                      key: String = "rzp_test_fixture", currency: String = "INR") -> AuctionCheckout {
            AuctionCheckout(bookingId: "booking-fixture", orderId: "order-fixture", keyId: key,
                amountPaise: amount, bookingFeePaise: fee, gstPaise: gst, carAdvancePaise: 0, currency: currency)
        }
        assert(auction.isOpen)
        func changedAuction(_ changes: [String: Any]) throws -> Auction {
            var value = try JSONSerialization.jsonObject(with: Data(json.utf8)) as! [String: Any]
            value.merge(changes) { _, new in new }
            return try JSONDecoder().decode(Auction.self, from: JSONSerialization.data(withJSONObject: value))
        }
        let ended = try changedAuction(["endsAt": "2020-01-01T00:00:00Z"])
        assert(!ended.isOpen && ended.paymentUnavailableReason == "This auction has ended.")
        let upcoming = try changedAuction(["startsAt": "2098-01-01T00:00:00Z"])
        assert(!upcoming.isOpen && upcoming.paymentUnavailableReason != nil)
        let booked = try changedAuction(["status": "booked"])
        assert(!booked.isOpen && booked.paymentUnavailableReason != nil)
        let invalidStart = try changedAuction(["startsAt": "invalid"])
        assert(!invalidStart.isOpen, "An invalid schedule must never enable payment.")
        let invalidEnd = try changedAuction(["endsAt": "invalid"])
        assert(!invalidEnd.isOpen)
        let reserved = try changedAuction(["status": "reserved"])
        assert(reserved.isOpen, "An existing reservation must allow the server to resume its order.")
        assert(checkout().matches(auction, live: false))
        assert(!checkout().matches(auction, live: true), "A production app must reject a test key.")
        assert(checkout(key: "rzp_live_fixture").matches(auction, live: true))
        assert(!checkout(key: "rzp_live_fixture").matches(auction, live: false), "Debug must reject live payment keys.")
        assert(!checkout(amount: 100000).matches(auction, live: false), "A stale pre-GST total must be rejected.")
        assert(!checkout(gst: 0).matches(auction, live: false), "GST breakdown must match the reviewed amount.")
        assert(!checkout(fee: 50000).matches(auction, live: false), "A changed fee requires another review.")
        assert(!checkout(currency: "USD").matches(auction, live: false))
        assert(AppDate.parse("2026-12-12T12:00:00.123Z") != nil)
        assert(AppDate.parse("2026-12-12T12:00:00Z") != nil)
        assert(AppDate.parse("not a date") == nil)
        let pending = """
        {"id":"b","auctionId":"a","carName":"Fixture","price":450000,
         "advancePaid":0,"transactionId":"","bookedAt":"2026-12-12T12:00:00Z","status":"pending"}
        """
        let booking = try JSONDecoder().decode(AuctionBooking.self, from: Data(pending.utf8))
        assert(!booking.confirmed, "A pending payment must never appear as a confirmed booking.")
        print("Payment contract checks passed: amount, GST, currency, key environment, date parsing and pending status.")
    }
}
