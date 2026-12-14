import SwiftUI

struct EnquiryScreen: View {
    @ObservedObject var auth: AuthStore
    let car: Car
    @ObservedObject private var dealer = DealerStore.shared
    @State private var message = ""
    @State private var idempotencyKey = UUID().uuidString
    @State private var busy = false
    @State private var submitted = false
    @State private var errorMessage: String?
    private var whatsappURL: URL {
        var components = URLComponents(url: dealer.whatsappURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "text", value: car.isSold ? "Hi CARS 365, I saw the sold \(car.name). Please contact me if a similar car becomes available." : "Hi CARS 365, I am interested in \(car.name) (\(car.priceText)). Please share more details.")]
        return components.url ?? dealer.whatsappURL
    }
    var body: some View {
        AndroidForm {
            AndroidSection {
                HStack(spacing: 12) {
                    CarPhoto(url: car.coverImage?.thumbnailURL).frame(width: 90, height: 65).clipped().clipShape(RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 5) {
                        Text(car.priceText).font(Cars365Style.font(18, .bold))
                        Text(car.name).font(Cars365Style.font(14)).foregroundStyle(Cars365Style.secondary)
                    }
                }
            }
            AndroidSection("Contact CARS 365") {
                Link(destination: dealer.phoneURL) { Label("Call \(dealer.phone)", systemImage: "phone.fill") }.buttonStyle(BrandButtonStyle())
                Link(destination: whatsappURL) { Label("WhatsApp", systemImage: "message.fill") }.buttonStyle(BrandButtonStyle(outlined: true))
            }
            if submitted {
                AndroidSection {
                    Label("Your enquiry has been sent.", systemImage: "checkmark.circle.fill").foregroundStyle(Cars365Style.green)
                    Text("The seller can reach back through the team channel.").font(Cars365Style.font(14)).foregroundStyle(Cars365Style.secondary)
                }
            } else {
                AndroidSection("Or send an in-app enquiry") {
                    TextEditor(text: $message).frame(minHeight: 120).accessibilityLabel("Enquiry message")
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Cars365Style.border))
                        .onChange(of: message) { message = String($0.prefix(1000)) }
                    if let errorMessage { Text(errorMessage).foregroundStyle(.red).font(Cars365Style.font(13)) }
                    Button {
                        Task {
                            busy = true; defer { busy = false }
                            do {
                                try await auth.createEnquiry(carId: car.id, message: message.trimmingCharacters(in: .whitespacesAndNewlines), idempotencyKey: idempotencyKey)
                                submitted = true; errorMessage = nil
                            } catch { errorMessage = error.localizedDescription }
                        }
                    } label: { HStack { Text(busy ? "Sending…" : "Send enquiry"); if busy { ProgressView().tint(.white) } } }
                        .buttonStyle(BrandButtonStyle()).disabled(busy || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }.androidPageTitle(AndroidCopy.text("contact_seller"))
    }
}
