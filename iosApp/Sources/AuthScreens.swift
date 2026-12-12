import SwiftUI

struct ProfileScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @State private var showingSignIn = false
    @State private var name = ""
    @State private var email = ""
    @State private var city = ""
    @State private var savedMessage: String?

    var body: some View {
        Group {
            if let customer = auth.customer {
                Form {
                    Section("Account") {
                        LabeledContent("Mobile number", value: customer.phone ?? "")
                        TextField("Full name", text: $name)
                            .textContentType(.name)
                        TextField("Email address", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        TextField("City", text: $city)
                            .textContentType(.addressCity)
                    }
                    Section {
                        NavigationLink("Saved cars") {
                            SavedCarsScreen(auth: auth, inventory: inventory)
                        }
                        NavigationLink("My enquiries") {
                            MyEnquiriesScreen(auth: auth)
                        }
                        NavigationLink("Auctions") { AuctionsScreen(auth: auth, inventory: inventory) }
                        NavigationLink("My bookings") { AuctionBookingsScreen(auth: auth) }
                        NavigationLink("My documents") {
                            CustomerDocumentsScreen()
                        }
                        NavigationLink("Location") { LocationScreen(auth: auth) }
                        NavigationLink("Notifications") {
                            NotificationsScreen(auth: auth)
                        }
                        NavigationLink("About CARS 365") {
                            AboutSupportScreen(page: .about)
                        }
                        NavigationLink("FAQ and support") {
                            AboutSupportScreen(page: .faq)
                        }
                    }
                    Section("Legal") {
                        NavigationLink("Language") { LanguageScreen() }
                        Link("Privacy Policy", destination: URL(string: "https://cars365.co/privacy/")!)
                        Link("Terms and Conditions", destination: URL(string: "https://cars365.co/terms/")!)
                    }
                    Section {
                        Button {
                            Task {
                                savedMessage = nil
                                if await auth.saveProfile(name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                                    email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                                    city: city.trimmingCharacters(in: .whitespacesAndNewlines)) {
                                    savedMessage = "Profile saved"
                                }
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if auth.isBusy { ProgressView().padding(.trailing, 8) }
                                Text("Save profile").fontWeight(.semibold)
                                Spacer()
                            }
                        }
                        .disabled(auth.isBusy || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if let savedMessage {
                        Section { Text(savedMessage).foregroundStyle(Cars365Style.green) }
                    }
                    if let error = auth.errorMessage {
                        Section { Text(error).foregroundStyle(.red) }
                    }
                    Section {
                        Button("Sign out", role: .destructive) {
                            Task { await auth.logout() }
                        }
                        NavigationLink("Delete account") {
                            DeleteAccountScreen(auth: auth)
                        }
                    }
                }
            } else {
                VStack(spacing: 18) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 52, weight: .ultraLight))
                        .foregroundStyle(Cars365Style.green)
                    Text("Your CARS 365 account")
                        .font(.title2.bold())
                    Text("Sign in to manage your profile and car enquiries.")
                        .font(.body)
                        .foregroundStyle(Cars365Style.secondary)
                        .multilineTextAlignment(.center)
                    Button("Sign in") { showingSignIn = true }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Cars365Style.green, in: RoundedRectangle(cornerRadius: 14))
                    HStack(spacing: 20) {
                        Link("Privacy", destination: URL(string: "https://cars365.co/privacy/")!)
                        Link("Terms", destination: URL(string: "https://cars365.co/terms/")!)
                    }
                    .font(.footnote)
                    NavigationLink("Language") { LanguageScreen() }
                    NavigationLink("About CARS 365") { AboutSupportScreen(page: .about) }
                    NavigationLink("FAQ and support") { AboutSupportScreen(page: .faq) }
                }
                .padding(28)
            }
        }
        .navigationTitle("Profile")
        .sheet(isPresented: $showingSignIn) {
            SignInScreen(auth: auth) { showingSignIn = false }
        }
        .task { await auth.loadProfile() }
        .onChange(of: auth.session?.accessToken) { _ in
            name = auth.customer?.name ?? ""
            email = auth.customer?.email ?? ""
            city = auth.customer?.city ?? ""
        }
        .onAppear {
            name = auth.customer?.name ?? ""
            email = auth.customer?.email ?? ""
            city = auth.customer?.city ?? ""
        }
    }
}

struct SignInScreen: View {
    @ObservedObject var auth: AuthStore
    let onDone: () -> Void
    @State private var phone = ""
    @State private var code = ""
    @State private var challenge: OtpChallenge?
    @State private var busy = false
    @State private var errorMessage: String?
    @State private var resendRemaining = 0
    @State private var completingProfile = false
    @State private var registrationName = ""
    @State private var registrationCity = ""

    private var validPhone: Bool {
        phone.count == 10 && phone.first.map { "6789".contains($0) } == true
    }

    var body: some View {
        NavigationStack {
            Form {
                if completingProfile {
                    Section("Complete your profile") {
                        TextField("Full name", text: $registrationName).textContentType(.name)
                        TextField("City", text: $registrationCity).textContentType(.addressCity)
                        Button("Save and continue") {
                            Task {
                                if await auth.saveProfile(name: registrationName.trimmingCharacters(in: .whitespacesAndNewlines), email: "", city: registrationCity) {
                                    onDone()
                                } else { errorMessage = auth.errorMessage }
                            }
                        }.disabled(auth.isBusy || registrationName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2)
                    }
                } else if let challenge {
                    Section {
                        Text("Enter the 4-digit code sent to \(phone).")
                            .foregroundStyle(Cars365Style.secondary)
                        TextField("Verification code", text: $code)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .onChange(of: code) { code = String($0.filter(\.isNumber).prefix(4)) }
                    }
                    Section {
                        Button("Verify and continue") {
                            Task {
                                busy = true
                                defer { busy = false }
                                do {
                                    try await auth.verify(challengeId: challenge.challengeId, code: code)
                                    if auth.customer?.profileComplete == true { onDone() }
                                    else { completingProfile = true }
                                } catch {
                                    code = ""
                                    errorMessage = error.localizedDescription
                                }
                            }
                        }
                        .disabled(code.count != 4 || busy)
                        Button(resendRemaining > 0 ? "Resend in \(resendRemaining)s" : "Resend code") {
                            Task {
                                busy = true
                                defer { busy = false }
                                do {
                                    let renewed = try await auth.resend(challengeId: challenge.challengeId)
                                    self.challenge = renewed
                                    resendRemaining = renewed.resendAfterSeconds ?? 30
                                    code = ""
                                    errorMessage = nil
                                } catch { errorMessage = error.localizedDescription }
                            }
                        }
                        .disabled(resendRemaining > 0 || busy)
                        Button("Change number") {
                            self.challenge = nil
                            code = ""
                            errorMessage = nil
                        }
                    }
                } else {
                    Section {
                        Text("We’ll send a one-time code to your mobile number.")
                            .foregroundStyle(Cars365Style.secondary)
                        TextField("10-digit mobile number", text: $phone)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                            .onChange(of: phone) { phone = String($0.filter(\.isNumber).prefix(10)) }
                    }
                    Section {
                        Button("Send code") {
                            Task {
                                busy = true
                                defer { busy = false }
                                do {
                                    challenge = try await auth.send(phone: phone)
                                    resendRemaining = challenge?.resendAfterSeconds ?? 30
                                    errorMessage = nil
                                } catch { errorMessage = error.localizedDescription }
                            }
                        }
                        .disabled(!validPhone || busy)
                    }
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.red) }
                }
            }
            .navigationTitle(challenge == nil ? "Sign in" : "Verify number")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", action: onDone)
                }
            }
            .task(id: resendRemaining) {
                guard resendRemaining > 0 else { return }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if !Task.isCancelled { resendRemaining -= 1 }
            }
        }
        .tint(Cars365Style.green)
    }
}

private struct SavedCarsScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @State private var resolvedCars: [Car] = []
    @State private var loading = false

    private var idsKey: String { auth.savedCarIds.sorted().joined(separator: "|") }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                if loading && resolvedCars.isEmpty {
                    ProgressView("Loading saved cars…")
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else if resolvedCars.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "heart").font(.largeTitle).foregroundStyle(Cars365Style.green)
                        Text("No saved cars yet").font(.headline)
                        Text("Save a car from its detail screen to find it here.")
                            .font(.subheadline).foregroundStyle(Cars365Style.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    ForEach(resolvedCars) { car in
                        NavigationLink {
                            CarDetailScreen(car: car, inventory: inventory, auth: auth)
                        } label: { CarRow(car: car) }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
        }
        .navigationTitle("Saved cars")
        .task { await auth.loadFavorites() }
        .task(id: idsKey) {
            loading = true
            defer { loading = false }
            var found: [Car] = []
            for id in auth.savedCarIds.sorted() {
                if let cached = inventory.cars.first(where: { $0.id == id }) {
                    found.append(cached)
                } else if let fetched = try? await inventory.car(id: id) {
                    found.append(fetched)
                }
            }
            resolvedCars = found
        }
    }
}

private struct DeleteAccountScreen: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var auth: AuthStore
    @State private var confirming = false
    @State private var requested = false

    private let explanation = "This signs you out and requests permanent removal of your profile, saved cars, location and submitted app records. Private media will be removed. Some records already shared with staff or lenders may need separate removal. This action cannot be undone after processing starts."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(explanation)
                    .font(.body)
                    .foregroundStyle(Cars365Style.ink)
                if let error = auth.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
                if requested {
                    Label("Deletion requested. Your account is closed for further activity. Data removal is being processed.",
                        systemImage: "checkmark.circle")
                        .foregroundStyle(Cars365Style.green)
                    Button("Done") { dismiss() }
                } else {
                    Button("Delete account", role: .destructive) { confirming = true }
                        .disabled(auth.isBusy)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .navigationTitle("Delete account")
        .confirmationDialog("Delete your CARS 365 account?", isPresented: $confirming) {
            Button("Delete account", role: .destructive) {
                Task { requested = await auth.requestAccountDeletion() }
            }
        } message: { Text(explanation) }
    }
}
