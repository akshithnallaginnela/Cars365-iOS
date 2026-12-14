import SwiftUI
import UniformTypeIdentifiers

struct CustomerDocumentsScreen: View {
    @State private var showingPicker = false
    @State private var documents: [String] = []
    @State private var errorMessage: String?

    var body: some View {
        AndroidForm {
            AndroidSection {
                Label("Selected on this device only", systemImage: "lock.shield")
                    .font(Cars365Style.font(14, .semibold))
                    .foregroundStyle(Cars365Style.green)
                Text("Documents are not uploaded to CARS 365. Share them only when a staff member asks through an approved channel.")
                    .font(Cars365Style.font(12))
                    .foregroundStyle(Cars365Style.secondary)
            }
            AndroidSection("Selected documents") {
                if documents.isEmpty {
                    Text("No documents selected")
                        .foregroundStyle(Cars365Style.secondary)
                } else {
                    ForEach(documents.indices, id: \.self) { index in
                        HStack { Label(documents[index], systemImage: "doc.text").lineLimit(2); Spacer(); Button(role: .destructive) { documents.remove(at: index) } label: { Image(systemName: "trash").accessibilityLabel("Remove document") } }
                    }
                }
            }
            if let errorMessage {
                AndroidSection { Text(errorMessage).foregroundStyle(.red) }
            }
            AndroidSection {
                Button { showingPicker = true } label: {
                    Label("Choose documents", systemImage: "doc.badge.plus")
                }
            }
        }
        .androidPageTitle("My documents")
        .fileImporter(isPresented: $showingPicker,
                      allowedContentTypes: [.pdf, .image],
                      allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                documents.append(contentsOf: urls.map(\.lastPathComponent))
                errorMessage = nil
            case .failure:
                errorMessage = "The documents could not be selected. Please try again."
            }
        }
    }
}

enum AboutSupportPage: Equatable {
    case about
    case faq
}

struct AboutSupportScreen: View {
    let page: AboutSupportPage

    private let faqGroups: [(String, [String])] = [
        ("faq_buying", ["browse", "contact", "price", "warranty"]),
        ("faq_selling", ["sell", "photos", "submission", "changes"]),
        ("faq_loans", ["apply", "approval", "documents"]),
        ("faq_account", ["otp", "saved", "enquiries", "upload", "location", "offline", "help"])
    ]

    var body: some View {
        Group {
            if page == .about {
                aboutContent
            } else {
                AndroidForm {
                    ForEach(faqGroups, id: \.0) { group in
                        AndroidSection(AndroidCopy.text(group.0)) {
                            ForEach(group.1, id: \.self) { key in
                                DisclosureGroup(AndroidCopy.text("faq_\(key)_q")) {
                                    Text(AndroidCopy.text("faq_\(key)_a").replacingOccurrences(of: "Android Settings", with: "iPhone Settings"))
                                        .font(Cars365Style.font(14)).foregroundStyle(Cars365Style.secondary).padding(.top, 6)
                                }
                            }
                        }
                    }
                }
            }
        }
        .androidPageTitle(page == .about ? "About CARS 365" : "FAQ and support")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var aboutContent: some View {
        AndroidForm {
            AndroidSection {
                Text("CARS 365")
                    .font(Cars365Style.font(28, .bold))
                    .foregroundStyle(Cars365Style.green)
                Text("A brand of Markandeya Car Bazar")
                    .font(Cars365Style.font(16, .semibold))
                Text(AndroidCopy.text("about_description"))
                    .foregroundStyle(Cars365Style.secondary)
            }
            AndroidSection(AndroidCopy.text("about_founder_title")) {
                Image("about_founder_portrait_new_logo").resizable().scaledToFit().frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 16))
                Text(AndroidCopy.text("about_founder_name")).font(Cars365Style.font(16, .semibold))
                Text(AndroidCopy.text("about_founder_role")).font(Cars365Style.font(14))
                Text(AndroidCopy.text("about_founder_bio"))
                Text(AndroidCopy.text("about_founder_vision")).foregroundStyle(Cars365Style.green)
            }
            AndroidSection(AndroidCopy.text("about_offer_title")) {
                ForEach(["cars", "loans", "docs", "support"], id: \.self) { key in
                    Label(AndroidCopy.text("about_offer_\(key)"), systemImage: "checkmark.circle")
                }
            }
            AndroidSection(AndroidCopy.text("our_mission")) { Text(AndroidCopy.text("mission_detail")) }
            AndroidSection(AndroidCopy.text("our_vision")) { Text(AndroidCopy.text("vision_detail")) }
            AndroidSection("Visit us") {
                Text("Near Kiran International School, Keshavnagar, Hanuman Nagar Colony, Boduppal, Hyderabad, Telangana 500092")
                    .font(Cars365Style.font(14))
                Link(destination: URL(string: "https://maps.google.com/?q=Markandeya+Car+Bazar+Boduppal+Hyderabad")!) {
                    Label("Open directions", systemImage: "map")
                }
            }
            AndroidSection("Contact") {
                Link(destination: URL(string: "tel:+919912445588")!) {
                    Label("Call +91 99124 45588", systemImage: "phone")
                }
                Link(destination: URL(string: "mailto:contact@cars365.in")!) {
                    Label("contact@cars365.in", systemImage: "envelope")
                }
                Link("WhatsApp support", destination: URL(string: "https://wa.me/919912445588")!)
            }
        }
    }
}
