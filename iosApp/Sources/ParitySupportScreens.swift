import SwiftUI
import UniformTypeIdentifiers

struct CustomerDocumentsScreen: View {
    @State private var showingPicker = false
    @State private var documents: [String] = []
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                Label("Selected on this device only", systemImage: "lock.shield")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Cars365Style.green)
                Text("Documents are not uploaded to CARS 365. Share them only when a staff member asks through an approved channel.")
                    .font(.footnote)
                    .foregroundStyle(Cars365Style.secondary)
            }
            Section("Selected documents") {
                if documents.isEmpty {
                    Text("No documents selected")
                        .foregroundStyle(Cars365Style.secondary)
                } else {
                    ForEach(documents.indices, id: \.self) { index in
                        Label(documents[index], systemImage: "doc.text")
                            .lineLimit(2)
                    }
                    .onDelete { documents.remove(atOffsets: $0) }
                }
            }
            if let errorMessage {
                Section { Text(errorMessage).foregroundStyle(.red) }
            }
            Section {
                Button { showingPicker = true } label: {
                    Label("Choose documents", systemImage: "doc.badge.plus")
                }
            }
        }
        .navigationTitle("My documents")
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

    private let faqs: [(String, String)] = [
        ("How do I enquire about a car?", "Open a car listing and send an enquiry. CARS 365 will contact you using the details on your account."),
        ("Can I request a vehicle loan?", "You can request a callback about loan options. This app does not approve a loan or check eligibility."),
        ("What happens after I submit a sell request?", "The CARS 365 team reviews the vehicle details and contacts you about next steps."),
        ("How do I get help with my account?", "Contact CARS 365 support by phone or email. Never share an OTP with anyone."),
    ]

    var body: some View {
        Group {
            if page == .about {
                aboutContent
            } else {
                List {
                    ForEach(faqs, id: \.0) { faq in
                        DisclosureGroup(faq.0) {
                            Text(faq.1)
                            .font(.subheadline)
                            .foregroundStyle(Cars365Style.secondary)
                            .padding(.top, 6)
                        }
                    }
                }
            }
        }
        .navigationTitle(page == .about ? "About CARS 365" : "FAQ and support")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var aboutContent: some View {
        List {
            Section {
                Text("CARS 365")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Cars365Style.green)
                Text("A brand of Markandeya Car Bazar")
                    .font(.headline)
                Text("Browse cars, contact our team, and request support for buying, selling, and vehicle-loan callbacks.")
                    .foregroundStyle(Cars365Style.secondary)
            }
            Section("Visit us") {
                Text("Near Kiran International School, Keshavnagar, Hanuman Nagar Colony, Boduppal, Hyderabad, Telangana 500092")
                    .font(.subheadline)
                Link(destination: URL(string: "https://maps.google.com/?q=Markandeya+Car+Bazar+Boduppal+Hyderabad")!) {
                    Label("Open directions", systemImage: "map")
                }
            }
            Section("Contact") {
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
