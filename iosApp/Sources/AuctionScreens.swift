import SwiftUI
import UIKit

struct AuctionsScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @State private var auctions: [Auction] = []
    @State private var loading = false
    @State private var errorMessage: String?
    @State private var upcoming = false

    var body: some View {
        List {
            SankrantiAuctionBanner(width: UIScreen.main.bounds.width - 32, showsAction: false)
                .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(SankrantiStyle.cream)
                .listRowSeparator(.hidden)
            Picker("Auctions", selection: $upcoming) {
                Text("Live").tag(false)
                Text("Upcoming").tag(true)
            }.pickerStyle(.segmented)
            if loading && auctions.isEmpty { ProgressView("Loading auctions…") }
            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
                Button("Try again") { Task { await load() } }
            }
            ForEach(auctions.filter { ((AppDate.parse($0.startsAt ?? "") ?? .distantPast) > Date()) == upcoming }) { auction in
                NavigationLink {
                    AuctionDetailScreen(auctionId: auction.id, auth: auth, inventory: inventory)
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        if let image = auction.imageUrl.flatMap(URL.init(string:)) {
                            AsyncImage(url: image) { image in image.resizable().scaledToFill() }
                                placeholder: { Color.secondary.opacity(0.12) }
                                .frame(height: 160).clipped().clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        Text(auction.carName).font(.headline)
                        Text(rupees(Double(auction.price))).font(.title3.bold()).foregroundStyle(Cars365Style.green)
                        Text(auction.status.capitalized).font(.caption.weight(.semibold))
                        if upcoming, let start = auction.startsAt.flatMap(AppDate.parse) {
                            Text(start, style: .date) + Text(" ") + Text(start, style: .time)
                        }
                        if !upcoming, let end = AppDate.parse(auction.endsAt), end > Date() {
                            AuctionCountdown(end: end, compact: true)
                        }
                    }.padding(.vertical, 5)
                }
            }
            if !loading && errorMessage == nil && auctions.isEmpty { Text("No auctions available right now.") }
        }
        .scrollContentBackground(.hidden)
        .background(SankrantiStyle.cream)
        .navigationTitle("Auctions")
        .toolbar { NavigationLink("My bookings") { AuctionBookingsScreen(auth: auth) } }
        .task { await load() }
        .refreshable { await load() }
    }
    private func load() async {
        loading = true
        defer { loading = false }
        do {
            let result: AuctionList = try await MobileAPI.request("api/v1/auctions")
            auctions = result.auctions
            errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }
}

private struct AuctionCountdown: View {
    let end: Date
    var compact = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let urgent = end.timeIntervalSince(timeline.date) <= 10 * 60
            let tint = urgent ? Color.orange : Cars365Style.green

            ViewThatFits(in: .horizontal) {
                countdown(tint: tint, showLabel: true)
                countdown(tint: tint, showLabel: false)
            }
            .padding(.horizontal, compact ? 11 : 15)
            .padding(.vertical, compact ? 7 : 11)
            .frame(maxWidth: compact ? nil : .infinity, alignment: .leading)
            .background(tint.opacity(0.10), in: Capsule())
            .overlay(Capsule().strokeBorder(tint.opacity(0.22), lineWidth: 1))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Auction time remaining")
            .accessibilityValue(Text(end, style: .timer))
        }
    }

    private func countdown(tint: Color, showLabel: Bool) -> some View {
        HStack(spacing: compact ? 7 : 10) {
            Image(systemName: "timer")
                .font(.system(size: compact ? 16 : 20, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
            if showLabel {
                Text("Time left")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            Text(end, style: .timer)
                .font(.system(size: compact ? 17 : 23, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(tint)
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct AuctionDetailScreen: View {
    let auctionId: String
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @StateObject private var payment = AuctionPaymentStore()
    @State private var auction: Auction?
    @State private var payerName = ""
    @State private var agreed = false
    @State private var showSignIn = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            if let auction {
                Section {
                    Text(auction.carName).font(.title2.bold())
                    Text(rupees(Double(auction.price))).font(.title.bold()).foregroundStyle(Cars365Style.green)
                    Text(auction.status.capitalized)
                    if let end = AppDate.parse(auction.endsAt), end > Date() {
                        AuctionCountdown(end: end)
                    }
                    NavigationLink("View vehicle details") {
                        AuctionCarScreen(carId: auction.carId, inventory: inventory, auth: auth)
                    }
                }
                if let confirmed = payment.booking {
                    Section { BookingReceiptView(booking: confirmed) }
                } else if auth.session == nil {
                    Section { Button("Sign in to book") { showSignIn = true } }
                } else {
                    Section("Review payment") {
                        TextField("Payer full name", text: $payerName).textContentType(.name)
                        if auction.bookingFeePaise > 0 {
                            LabeledContent("Booking service fee", value: rupees(Double(auction.bookingFeePaise) / 100))
                            LabeledContent("GST", value: rupees(Double(auction.gstPaise) / 100))
                        }
                        if auction.carAdvancePaise > 0 {
                            LabeledContent("Car advance", value: rupees(Double(auction.carAdvancePaise) / 100))
                        }
                        LabeledContent("Total payable", value: rupees(Double(auction.advancePaise) / 100)).bold()
                        if auction.bookingFeePaise > 0 {
                            Text("This is a booking service fee plus GST. It is not a car advance. The vehicle price is payable separately.")
                                .font(.footnote)
                        }
                        Toggle("I have reviewed the amount and the booking terms.", isOn: $agreed)
                        Link("Read booking terms", destination: URL(string: "https://cars365.co/terms/")!)
                    }
                }
            } else if errorMessage == nil { ProgressView("Loading auction…") }
            if let errorMessage {
                Section {
                    Text(errorMessage).foregroundStyle(.red)
                    Button("Retry") { Task { await load() } }
                }
            }
            if payment.busy { Section { ProgressView("Checking payment…") } }
            if let message = payment.message, payment.canCheckStatus {
                Section {
                    Text(message).foregroundStyle(.secondary)
                    if payment.canCheckStatus {
                        Button("Check payment status") { Task { await payment.checkStatus() } }.disabled(payment.busy)
                    }
                    NavigationLink("My bookings") { AuctionBookingsScreen(auth: auth) }
                }
            }
        }
        .navigationTitle("Auction")
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let auction, payment.booking == nil, auth.session != nil {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    VStack(spacing: 8) {
                        if let message = payment.message, !payment.canCheckStatus {
                            Text(message).font(.footnote).foregroundStyle(.red)
                                .accessibilityIdentifier("auction.paymentError")
                        }
                        if let reason = auction.paymentUnavailableReason {
                            Text(reason).font(.footnote).foregroundStyle(.secondary)
                        } else if !agreed {
                            Text("Review the total and accept the booking terms to pay.")
                                .font(.footnote).foregroundStyle(.secondary)
                        } else if !(2...100).contains(payerName.trimmingCharacters(in: .whitespacesAndNewlines).count) {
                            Text("Enter the payer's full name to continue.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Button {
                            Task { await payment.start(auction: auction, payerName: payerName, auth: auth) }
                        } label: {
                            HStack(spacing: 10) {
                                if payment.busy { ProgressView().tint(.white) }
                                Text(payment.busy ? "Preparing checkout…" : "Pay " + rupees(Double(auction.advancePaise) / 100))
                            }.frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BrandButtonStyle())
                        .disabled(payment.busy || payment.presentingCheckout || !auction.isOpen || !agreed
                            || !(2...100).contains(payerName.trimmingCharacters(in: .whitespacesAndNewlines).count))
                        .accessibilityIdentifier("auction.pay")
                    }.padding(16).background(Color.white)
                }
            }
        }
        .sheet(isPresented: $showSignIn) { SignInScreen(auth: auth) { showSignIn = false } }
        .fullScreenCover(isPresented: $payment.presentingCheckout) {
            NativeAuctionCheckout(payment: payment).interactiveDismissDisabled()
        }
        .task(id: auctionId) { await load() }
        .task(id: auth.customer?.id) {
            payerName = auth.customer?.name ?? ""
            payment.recover(auth: auth)
        }
        .refreshable { await load() }
    }
    private func load() async {
        do { auction = try await MobileAPI.request("api/v1/auctions/\(auctionId)"); errorMessage = nil }
        catch is CancellationError { }
        catch { errorMessage = error.localizedDescription }
    }
}

private struct AuctionCarScreen: View {
    let carId: String
    @ObservedObject var inventory: InventoryStore
    @ObservedObject var auth: AuthStore
    @State private var car: Car?
    @State private var errorMessage: String?
    var body: some View {
        Group {
            if let car { CarDetailScreen(car: car, inventory: inventory, auth: auth) }
            else if let errorMessage { Text(errorMessage).padding() }
            else { ProgressView("Loading vehicle…") }
        }.task {
            do { car = try await inventory.car(id: carId) }
            catch { errorMessage = error.localizedDescription }
        }
    }
}

struct AuctionBookingsScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var bookings: [AuctionBooking] = []
    @State private var errorMessage: String?
    @State private var signIn = false
    var body: some View {
        List {
            if auth.session == nil { Button("Sign in to view bookings") { signIn = true } }
            else {
                if bookings.isEmpty && errorMessage == nil { Text("No bookings yet. Pull to refresh payment status.") }
                ForEach(bookings) { booking in
                    NavigationLink {
                        ScrollView { BookingReceiptView(booking: booking).padding(20) }.navigationTitle("Booking")
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(booking.carName).font(.headline)
                            Text(booking.status.replacingOccurrences(of: "_", with: " ").capitalized)
                            Text("Reference: \(booking.id)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            }
        }
        .navigationTitle("My bookings")
        .sheet(isPresented: $signIn) { SignInScreen(auth: auth) { signIn = false } }
        .task(id: auth.customer?.id) { bookings = []; await load() }
        .refreshable { await load() }
    }
    private func load() async {
        guard let owner = auth.customer?.id else { return }
        do {
            let result: AuctionBookingList = try await auth.apiRequest("api/v1/me/auction-bookings")
            guard owner == auth.customer?.id else { return }
            bookings = result.bookings
            errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }
}

private struct BookingReceiptView: View {
    let booking: AuctionBooking
    @State private var receiptURL: URL?
    @State private var errorMessage: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(booking.confirmed ? "Booking confirmed" : "Payment status: " + booking.status,
                systemImage: booking.confirmed ? "checkmark.circle.fill" : "clock")
                .font(.title2.bold()).foregroundStyle(Cars365Style.green)
            Text(booking.carName).font(.headline)
            Text("Booking ID: \(booking.id)").font(.footnote).textSelection(.enabled)
            if booking.confirmed {
                Text("Payer: \(booking.payerName ?? booking.customerName ?? "")")
                Text("Paid: \(rupees(booking.paymentTotalPaid ?? booking.advancePaid))")
                Text("Transaction: \(booking.transactionId)").textSelection(.enabled)
                Text("Booked: \(booking.bookedAt)").font(.footnote)
                Button("Prepare PDF receipt") {
                    do { receiptURL = try receipt() } catch { errorMessage = error.localizedDescription }
                }
                if let receiptURL { ShareLink("Save or share receipt", item: receiptURL) }
            } else {
                Text("If money was debited, do not pay again. Contact CARS 365 with your booking ID.")
            }
            Link("Call CARS 365", destination: URL(string: "tel:+919912445588")!)
            if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
        }
    }
    private func receipt() throws -> URL {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        let data = renderer.pdfData { context in
            context.beginPage()
            let text = """
            CARS 365 — Booking receipt
            Markandeya Car Bazar

            Vehicle: \(booking.carName)
            Booking ID: \(booking.id)
            Customer: \(booking.customerName ?? "")
            Payer: \(booking.payerName ?? "")
            Vehicle price: \(rupees(Double(booking.price)))
            Car advance paid: \(rupees(booking.advancePaid))
            Booking service fee: \(rupees(booking.bookingFeePaid ?? 0))
            GST: \(rupees(booking.gstPaid ?? 0))
            Total paid: \(rupees(booking.paymentTotalPaid ?? booking.advancePaid))
            Transaction: \(booking.transactionId)
            Date: \(booking.bookedAt)

            This confirms the booking payment. It is not a vehicle tax invoice.
            Support: +91 99124 45588
            """
            (text as NSString).draw(in: CGRect(x: 40, y: 50, width: 515, height: 740),
                withAttributes: [.font: UIFont.systemFont(ofSize: 15)])
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("CARS365-receipt-\(booking.id).pdf")
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}
