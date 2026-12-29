import SwiftUI

struct ProfileScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    @State private var loggingOut = false
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                VStack(spacing: 14) {
                    AndroidCard(radius: 20, elevation: 2) {
                        HStack(spacing: 12) {
                            ZStack(alignment: .bottomTrailing) {
                                MaterialIcon(name: "person", size: 42).foregroundStyle(Color(hex: 0x15803D))
                                    .frame(width: 68, height: 68).background(Color(hex: 0xD7F0DB), in: Circle())
                                MaterialIcon(name: "camera_alt", size: 14).foregroundStyle(.white)
                                    .frame(width: 24, height: 24).background(Color(hex: 0x15803D), in: Circle())
                            }
                            VStack(alignment: .leading, spacing: 5) {
                                Text(auth.customer?.name?.isEmpty == false ? auth.customer!.name! : AndroidCopy.text("profile_title")).font(Cars365Style.font(17, .bold)).foregroundStyle(Color(hex: 0x0F172A)).lineLimit(1)
                                HStack(spacing: 3) { MaterialIcon(name: "location_on", size: 14); Text(auth.customer?.city ?? "Hyderabad").font(Cars365Style.font(13, .semibold)) }.foregroundStyle(Color(hex: 0x334155))
                                Text(AndroidCopy.text("profile_enthusiast") + " | " + AndroidCopy.text("profile_exploring")).font(Cars365Style.font(11.5)).foregroundStyle(Color(hex: 0x64748B)).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                            NavigationLink { EditProfileScreen(auth: auth) } label: {
                                HStack(spacing: 3) { Text("Edit Profile").font(Cars365Style.font(12, .semibold)); MaterialIcon(name: "chevron_right", size: 13) }
                                    .padding(.horizontal, 10).padding(.vertical, 6).overlay(Capsule().stroke(Cars365Style.green, lineWidth: 1.5))
                            }.buttonStyle(.plain).foregroundStyle(Cars365Style.green)
                        }
                    }.overlay(RoundedRectangle(cornerRadius: 20).stroke(SankrantiStyle.gold.opacity(0.75)))
                    HStack(spacing: 10) {
                        NavigationLink { MyEnquiriesScreen(auth: auth) } label: { stat("—", key: "profile_enquiries", icon: "question_answer", tint: 0x16A34A, fill: 0xDCFCE7) }
                        NavigationLink { SavedCarsScreen(auth: auth, inventory: inventory) } label: { stat(String(auth.savedCarIds.count), key: "profile_saved_title", icon: "favorite", tint: 0xE11D48, fill: 0xFFE4E6) }
                        NavigationLink { CustomerDocumentsScreen() } label: { stat("—", key: "profile_documents", icon: "description", tint: 0x0284C7, fill: 0xE0F2FE) }
                    }.buttonStyle(.plain)
                    SankrantiDivider()
                    section("profile_account", trailing: "profile_activity")
                    AndroidCard(padding: 0, radius: 18, elevation: 2) {
                        VStack(spacing: 0) {
                            NavigationLink { DeleteAccountScreen(auth: auth) } label: {
                                row("delete_account_title", subtitle: "delete_account_subtitle", icon: "delete_outline", tint: 0xDC2626, fill: 0xFEE2E2)
                            }
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            NavigationLink { MyEnquiriesScreen(auth: auth) } label: { row("my_enquiries", subtitle: "profile_enquiries_detail", icon: "question_answer", tint: 0x16A34A, fill: 0xDCFCE7) }
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            NavigationLink { SavedCarsScreen(auth: auth, inventory: inventory) } label: { row("profile_saved_title", subtitle: "profile_saved_detail", icon: "favorite", tint: 0xE11D48, fill: 0xFFE4E6) }
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            NavigationLink { CustomerDocumentsScreen() } label: { row("my_documents", subtitle: "profile_documents_detail", icon: "description", tint: 0x0284C7, fill: 0xE0F2FE) }
                        }.buttonStyle(.plain)
                    }
                    section("profile_app", trailing: "profile_more")
                    AndroidCard(padding: 0, radius: 18, elevation: 2) {
                        VStack(spacing: 0) {
                            NavigationLink { NotificationsScreen(auth: auth) } label: { row("notification_title", subtitle: "notification_subtitle", icon: "notifications_none") }
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            NavigationLink { AboutSupportScreen(page: .faq) } label: { row("faq_title", subtitle: "faq_subtitle", icon: "help_outline") }.accessibilityLabel("FAQ and support")
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            NavigationLink { AboutSupportScreen(page: .about) } label: { row("about_cars365", subtitle: "profile_about_detail", icon: "info", tint: 0x475569, fill: 0xF1F5F9) }
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            Link(destination: URL(string: "https://cars365.co/terms/")!) { row("terms_and_conditions", subtitle: "profile_terms_detail", icon: "verified_user", tint: 0x16A34A, fill: 0xDCFCE7) }
                            Divider().padding(.leading, 66).padding(.trailing, 16)
                            Link(destination: URL(string: "https://cars365.co/privacy/")!) { row("privacy_policy", subtitle: "profile_privacy_detail", icon: "lock", tint: 0x9333EA, fill: 0xF3E8FF) }
                        }.buttonStyle(.plain)
                    }
                    if auth.session != nil {
                        Button { loggingOut = true } label: {
                            AndroidMenuRow(title: "Logout", subtitle: AndroidCopy.text("profile_signout"), icon: "logout", tint: Color(hex: 0xDC2626), fill: Color(hex: 0xFEE2E2))
                                .padding(.horizontal, 14).background(Color(hex: 0xFFF9EF), in: RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(.plain).padding(.top, 14)
                    }
                }.padding(.horizontal, 16).padding(.bottom, 28)
            }
        }.clipped().background(Cars365Style.surface).toolbar(.hidden, for: .navigationBar)
            .confirmationDialog("Logout from CARS 365?", isPresented: $loggingOut) {
                Button("Logout", role: .destructive) { Task { await auth.logout() } }
            }.task { await auth.loadProfile() }
    }

    private var header: some View {
        VStack(spacing: 0) {
            SankrantiGarland()
            ZStack(alignment: .bottomTrailing) {
                LinearGradient(colors: [SankrantiStyle.cream, Color(hex: 0xFFE9BA)], startPoint: .topLeading, endPoint: .bottomTrailing)
                SankrantiPot().scaleEffect(0.86).padding(.trailing, 17).padding(.bottom, 5)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        BrandLogo(height: 44)
                        Spacer()
                        NavigationLink { EditProfileScreen(auth: auth) } label: { MaterialIcon(name: "settings", size: 22).frame(width: 44, height: 44) }.accessibilityLabel("Settings")
                    }
                    HStack(spacing: 4) {
                        Text("Happy Sankranti").font(.system(size: 22, weight: .bold, design: .serif)).foregroundStyle(SankrantiStyle.maroon)
                        SankrantiFloatingKite(size: 21, variant: 3).frame(width: 27, height: 32)
                    }
                    AndroidLabel(key: "profile_title", size: 27, weight: .bold).foregroundStyle(SankrantiStyle.green).padding(.top, 3)
                    AndroidLabel(key: "profile_manage", size: 13).foregroundStyle(Cars365Style.secondary)
                        .frame(width: 210, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Capsule().fill(SankrantiStyle.gold).frame(height: 4).frame(maxHeight: .infinity, alignment: .bottom)
            }.frame(height: 184).clipped()
        }
    }
    private func stat(_ value: String, key: String, icon: String, tint: UInt32, fill: UInt32) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(value).font(Cars365Style.font(20, .bold))
                    AndroidLabel(key: key, size: 11).foregroundStyle(Cars365Style.secondary).lineLimit(2).minimumScaleFactor(0.85)
                }
                Spacer(minLength: 0)
                MaterialIcon(name: icon, size: 17).foregroundStyle(Color(hex: tint)).frame(width: 34, height: 34).background(Color(hex: fill), in: Circle())
            }
            MaterialIcon(name: "chevron_right", size: 13).foregroundStyle(Color(hex: 0x94A3B8)).frame(maxWidth: .infinity, alignment: .trailing)
        }.frame(maxWidth: .infinity).padding(12).background(Color(hex: 0xFFF9ED), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(SankrantiStyle.gold.opacity(0.38)))
            .compositingGroup()
            .shadow(color: .black.opacity(0.14), radius: 3, y: 2)
    }
    private func section(_ key: String, trailing: String) -> some View {
        HStack {
            AndroidLabel(key: key, size: 19, weight: .bold).foregroundStyle(SankrantiStyle.maroon)
            Spacer()
            if key == "profile_account" {
                NavigationLink { MyEnquiriesScreen(auth: auth) } label: { HStack(spacing: 3) { AndroidLabel(key: trailing, size: 11); MaterialIcon(name: "chevron_right", size: 12) } }
            } else {
                NavigationLink { AboutSupportScreen(page: .about) } label: { HStack(spacing: 3) { AndroidLabel(key: trailing, size: 11); MaterialIcon(name: "chevron_right", size: 12) } }
            }
        }.foregroundStyle(SankrantiStyle.green).buttonStyle(.plain).padding(.top, 4)
    }
    private func row(_ key: String, subtitle: String, icon: String, tint: UInt32 = 0x1A8B4B, fill: UInt32 = 0xECF8E5) -> some View {
        AndroidMenuRow(title: AndroidCopy.text(key), subtitle: AndroidCopy.text(subtitle), icon: icon, tint: Color(hex: tint), fill: Color(hex: fill)).padding(.horizontal, 16)
    }
}

struct EditProfileScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var name = ""
    @State private var email = ""
    @State private var city = ""
    @State private var message: String?
    var body: some View {
        VStack(spacing: 0) {
            AndroidHeader(title: "Edit Profile")
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    AndroidLabel(key: "profile_update_detail", size: 14).foregroundStyle(Cars365Style.secondary)
                    AndroidCard {
                        VStack(alignment: .leading, spacing: 12) {
                            AndroidLabel(key: "full_name_label", size: 14, weight: .semibold)
                            TextField(AndroidCopy.text("profile_name_hint"), text: $name).textContentType(.name).textFieldStyle(BrandFieldStyle())
                            AndroidLabel(key: "email_address_label", size: 14, weight: .semibold)
                            TextField(AndroidCopy.text("profile_email_hint"), text: $email).keyboardType(.emailAddress).textContentType(.emailAddress).textInputAutocapitalization(.never).textFieldStyle(BrandFieldStyle())
                            Text("Mobile number").font(Cars365Style.font(14, .semibold))
                            Text(auth.customer?.phone ?? "").font(Cars365Style.font(16)).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Cars365Style.surface, in: RoundedRectangle(cornerRadius: 14))
                            Text("City").font(Cars365Style.font(14, .semibold))
                            TextField("City", text: $city).textContentType(.addressCity).textFieldStyle(BrandFieldStyle())
                        }
                    }
                    if let message { Text(message).foregroundStyle(Cars365Style.green) }
                    if let error = auth.errorMessage { Text(error).foregroundStyle(.red) }
                    Button("Save Changes") {
                        Task {
                            if await auth.saveProfile(name: name.trimmingCharacters(in: .whitespacesAndNewlines), email: email.trimmingCharacters(in: .whitespacesAndNewlines), city: city.trimmingCharacters(in: .whitespacesAndNewlines)) { message = "Profile saved" }
                        }
                    }.buttonStyle(BrandButtonStyle()).disabled(auth.isBusy || name.trimmingCharacters(in: .whitespacesAndNewlines).count < 2)
                    AndroidLabel(key: "profile_safe", size: 12).foregroundStyle(Cars365Style.secondary).frame(maxWidth: .infinity)
                }.padding(20)
            }
        }.background(Cars365Style.surface).toolbar(.hidden, for: .navigationBar)
            .onAppear { name = auth.customer?.name ?? ""; email = auth.customer?.email ?? ""; city = auth.customer?.city ?? "" }
    }
}
