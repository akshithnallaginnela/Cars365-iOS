import Combine
import SwiftUI

struct CustomerAppConfig: Decodable {
    var sellEnabled = true
    var loansEnabled = true
    var notificationsEnabled = true
    var maintenanceMessage: String?
}
struct DealerMedia: Decodable, Identifiable { let id: String; let slot: String; let url: String; let sortOrder: Int }
struct DealerSettings: Decodable { let settings: [String: String]; let appConfig: CustomerAppConfig; let media: [DealerMedia] }
struct CustomerReview: Decodable, Identifiable {
    let id: String; let customerName: String; let location: String?; let review: String; let rating: Int
}
struct CustomerReviews: Decodable { let reviews: [CustomerReview] }

@MainActor
final class DealerStore: ObservableObject {
    static let shared = DealerStore()
    @Published var settings: [String: String] = [:]
    @Published var config = CustomerAppConfig()
    @Published var media: [DealerMedia] = []
    @Published var reviews: [CustomerReview] = []
    private var refreshing = false
    func refresh() async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        if let result: DealerSettings = try? await MobileAPI.request("api/v1/settings") {
            settings = result.settings; config = result.appConfig; media = result.media
        }
        if let result: CustomerReviews = try? await MobileAPI.request("api/v1/testimonials") { reviews = result.reviews }
    }
    var phone: String { settings["phone"]?.filter(\.isNumber) ?? "919912445588" }
    var phoneURL: URL { URL(string: "tel:\(phone.count == 10 ? "+91" + phone : "+" + phone)")! }
    var whatsappURL: URL {
        let digits = (settings["whatsapp"] ?? phone).filter(\.isNumber)
        return URL(string: "https://wa.me/\(digits.count == 10 ? "91" + digits : digits)")!
    }
}

struct ServiceGate<Content: View>: View {
    let enabled: Bool
    let message: String?
    @ViewBuilder let content: () -> Content
    var body: some View {
        if enabled { content() }
        else {
            VStack(spacing: 16) {
                Image(systemName: "clock").font(.largeTitle)
                Text(message ?? "This service is temporarily unavailable. Please try again later.")
                    .multilineTextAlignment(.center)
            }.padding(30)
        }
    }
}

struct DealerMediaStrip: View {
    let slot: String
    @ObservedObject private var dealer = DealerStore.shared
    var body: some View {
        let items = dealer.media.filter { $0.slot == slot }
        if !items.isEmpty {
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(items) { item in
                        AsyncImage(url: URL(string: item.url)) { image in image.resizable().scaledToFill() }
                            placeholder: { Color.secondary.opacity(0.1) }
                            .frame(width: slot == "handover" ? 180 : 320, height: slot == "handover" ? 240 : 110)
                            .clipped().clipShape(RoundedRectangle(cornerRadius: 14))
                            .accessibilityLabel(slot == "handover" ? "Customer vehicle handover" : "CARS 365 information")
                    }
                }
            }
        }
    }
}

struct HomeDealerContent: View {
    @ObservedObject private var dealer = DealerStore.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            DealerMediaStrip(slot: "home_banner")
            if !dealer.reviews.isEmpty {
                Text("Customer reviews").font(.title2.bold())
                ForEach(dealer.reviews.prefix(5)) { review in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(review.customerName).font(.headline)
                        Text(String(repeating: "★", count: max(0, min(5, review.rating)))).foregroundStyle(.orange)
                        Text(review.review).font(.subheadline)
                    }.padding().frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background, in: RoundedRectangle(cornerRadius: 14))
                }
            }
            DealerMediaStrip(slot: "handover")
            HStack {
                Link("Call CARS 365", destination: dealer.phoneURL)
                Spacer()
                Link("WhatsApp", destination: dealer.whatsappURL)
            }
        }
    }
}
