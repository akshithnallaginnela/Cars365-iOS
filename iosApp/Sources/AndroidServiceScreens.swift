import SwiftUI

extension RequestStatus {
    var locksNewApplication: Bool { ["submitted", "in_review"].contains(status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) }
    var isApplication: Bool { ["submitted", "in_review", "approved", "shared_with_partner", "rejected"].contains(status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) }
}

struct ApplicationStatusCard: View {
    let request: RequestStatus
    let kind: String
    var body: some View {
        AndroidCard {
            VStack(alignment: .leading, spacing: 8) {
                let state = request.status.lowercased()
                let suffix = ["approved", "shared_with_partner"].contains(state) ? "approved" : state == "rejected" ? "rejected" : "pending"
                AndroidLabel(key: "\(kind)_status_\(suffix)_title", size: 16, weight: .bold)
                AndroidLabel(key: "\(kind)_status_\(suffix)_body", size: 13).foregroundStyle(Cars365Style.secondary)
                Text(request.id).font(Cars365Style.font(11)).foregroundStyle(Cars365Style.secondary).textSelection(.enabled)
            }
        }
    }
}

struct SellLandingScreen: View {
    @ObservedObject var auth: AuthStore
    @State private var registration = ""
    @State private var emptyWarning = false
    @State private var presentingForm = false
    @State private var controlSheet = false
    @State private var checking = true
    @State private var latest: RequestStatus?
    @State private var errorMessage: String?
    private var locked: Bool { latest?.locksNewApplication == true }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SankrantiGarland()
                Button(action: proceed) {
                    SankrantiHero(title: "Sell your car", subtitle: "A fresh start at a fair value")
                }.buttonStyle(.plain).disabled(checking || locked).padding(.horizontal, 16)
                if checking { ProgressView("Checking your request…").frame(maxWidth: .infinity).padding() }
                if let latest { ApplicationStatusCard(request: latest, kind: "sell").padding(.horizontal, 16) }
                if let errorMessage { ErrorNotice(message: errorMessage) { Task { await loadStatus() } }.padding(.horizontal, 16) }
                if !checking && !locked {
                    AndroidCard(padding: 16, radius: 20, elevation: 0) {
                        VStack(alignment: .leading, spacing: 7) {
                            AndroidLabel(key: "sell_start_label", size: 12, weight: .bold).tracking(0.7).foregroundStyle(SankrantiStyle.green)
                                .frame(maxWidth: .infinity)
                            AndroidLabel(key: "car_registration_number", size: 18, weight: .bold).foregroundStyle(SankrantiStyle.maroon)
                            TextField("TS09 AB 1234", text: $registration, prompt: Text("TS09 AB 1234").foregroundColor(Color(hex: 0x94A3B8))).textInputAutocapitalization(.characters).autocorrectionDisabled().textFieldStyle(BrandFieldStyle())
                                .onChange(of: registration) { registration = String($0.uppercased().prefix(40)); emptyWarning = false }
                            if emptyWarning { Text("Enter your car registration number.").font(Cars365Style.font(12)).foregroundStyle(.red) }
                            Button(action: proceed) {
                                HStack { AndroidLabel(key: "get_my_car_valuation", size: 15, weight: .bold); MaterialIcon(name: "arrow_forward", size: 20) }
                            }.buttonStyle(BrandButtonStyle())
                            HStack(spacing: 12) { Rectangle().fill(Cars365Style.border).frame(height: 1); Text("or").font(Cars365Style.font(12)).foregroundStyle(Color(hex: 0x94A3B8)); Rectangle().fill(Cars365Style.border).frame(height: 1) }
                            Button { presentingForm = true } label: {
                                AndroidLabel(key: "enter_car_details_manually", size: 14, weight: .semibold).underline().frame(maxWidth: .infinity, minHeight: 34)
                            }.buttonStyle(.plain).foregroundStyle(Color(hex: 0x15803D))
                            SankrantiRangoli(size: 23).frame(maxWidth: .infinity).frame(height: 19)
                        }
                    }.overlay(RoundedRectangle(cornerRadius: 20).stroke(SankrantiStyle.gold.opacity(0.8)))
                        .overlay(alignment: .topTrailing) { SankrantiCorner().rotationEffect(.degrees(180)).padding(2) }
                        .padding(.horizontal, 16)
                }
                VStack(alignment: .leading, spacing: 12) {
                    SankrantiPageHeading(title: AndroidCopy.text("sell_how"))
                    HStack(spacing: 10) {
                        sellStep(1, title: "step_car_details", subtitle: "sell_enter_info", icon: "directions_car")
                        sellStep(2, title: "step_share_photos", subtitle: "sell_upload_photos", icon: "search")
                        sellStep(3, title: "step_get_paid", subtitle: "sell_receive_offer", icon: "check_circle")
                    }
                    Button { controlSheet = true } label: {
                        AndroidMenuRow(title: AndroidCopy.text("sell_control"), subtitle: AndroidCopy.text("sell_review_decide"), icon: "verified_user")
                            .padding(.horizontal, 16).background(Color(hex: 0xEAF2D0), in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(SankrantiStyle.gold.opacity(0.42)))
                    }.buttonStyle(FestivalPressStyle())
                }.padding(.horizontal, 16)
            }.padding(.bottom, 36)
        }.background(Cars365Style.surface).toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $presentingForm) { SellFlowScreen(auth: auth, initialRegistration: registration) }
            .sheet(isPresented: $controlSheet) {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Your car. Your decision.").font(Cars365Style.font(22, .bold))
                    ForEach([("sell_review_offer", "sell_see_price"), ("sell_final_price", "sell_explain_price"), ("sell_talk_direct", "sell_next_step"), ("sell_accept_ready", "sell_confirm_agree")], id: \.0) { item in
                        AndroidMenuRow(title: AndroidCopy.text(item.0), subtitle: AndroidCopy.text(item.1), icon: "check_circle")
                    }
                    Button("Got it") { controlSheet = false }.buttonStyle(BrandButtonStyle())
                }.padding(24).presentationDetents([.medium, .large])
            }
            .task(id: auth.customer?.id) { await loadStatus() }
            .refreshable { await loadStatus() }
            .onChange(of: presentingForm) { if !$0 { Task { await loadStatus() } } }
    }
    private func proceed() {
        guard !checking, !locked else { return }
        guard !registration.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { emptyWarning = true; return }
        presentingForm = true
    }
    private func loadStatus() async {
        checking = true; defer { checking = false }
        guard auth.session != nil else { latest = nil; errorMessage = nil; return }
        let owner = auth.customer?.id
        do {
            let rows = try await auth.sellHistory()
            guard !Task.isCancelled, owner == auth.customer?.id else { return }
            latest = rows.first(where: \.isApplication); errorMessage = nil
        } catch { if owner == auth.customer?.id { errorMessage = error.localizedDescription } }
    }
    private func sellStep(_ number: Int, title: String, subtitle: String, icon: String) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                Text(String(number)).font(Cars365Style.font(11, .bold)).foregroundStyle(.white).frame(width: 20, height: 20).background(number == 1 ? Cars365Style.green : Color(hex: 0x94A3B8), in: Circle())
                MaterialIcon(name: icon, size: 24).foregroundStyle(number == 1 ? Cars365Style.green : Color(hex: 0x475569))
            }
            Spacer(minLength: 8)
            AndroidLabel(key: title, size: 12, weight: .bold).multilineTextAlignment(.center).foregroundStyle(number == 1 ? Cars365Style.green : Cars365Style.ink)
            AndroidLabel(key: subtitle, size: 10).foregroundStyle(Cars365Style.secondary).multilineTextAlignment(.center)
        }.padding(.horizontal, 8).padding(.vertical, 10).frame(maxWidth: .infinity).frame(height: 108)
            .background(number == 1 ? Color(hex: 0xE5F1C9) : Color(hex: 0xFFE5C4), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(SankrantiStyle.gold.opacity(0.3)))
    }
}

struct LoansLandingScreen: View {
    @ObservedObject var auth: AuthStore
    @ObservedObject var inventory: InventoryStore
    let openBuy: () -> Void
    @State private var checking = true
    @State private var latest: RequestStatus?
    private var locked: Bool { latest?.locksNewApplication == true }
    var body: some View {
        VStack(spacing: 0) {
            BrandTopBar(auth: auth, showActions: false)
            ScrollView {
                VStack(alignment: .leading, spacing: 13) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            AndroidLabel(key: "loan_headline", size: 30, weight: .bold).lineLimit(1).foregroundStyle(SankrantiStyle.green)
                            AndroidLabel(key: "loan_tagline", size: 14).foregroundStyle(Cars365Style.secondary)
                        }
                        Spacer(minLength: 0)
                        Button(action: openBuy) {
                            HStack(spacing: 6) { MaterialIcon(name: "directions_car", size: 17); AndroidLabel(key: "loan_car_types", size: 12, weight: .semibold); MaterialIcon(name: "arrow_forward", size: 16) }
                                .padding(.horizontal, 12).padding(.vertical, 9).background(Color(hex: 0xE7F5ED), in: Capsule())
                        }.buttonStyle(.plain)
                    }
                    if checking { ProgressView("Checking your request…").frame(maxWidth: .infinity).padding() }
                    if let latest { ApplicationStatusCard(request: latest, kind: "loan") }
                    NavigationLink { LoansScreen(auth: auth) } label: {
                        Image("loan_banner_new_logo")
                            .resizable()
                            .aspectRatio(932.0 / 295.0, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(SankrantiStyle.gold.opacity(0.65)))
                    }.buttonStyle(.plain).disabled(checking || locked).accessibilityLabel("Check car loan eligibility")
                    if !checking && !locked {
                        NavigationLink { LoansScreen(auth: auth) } label: { AndroidLabel(key: "loan_check", size: 16, weight: .bold) }.buttonStyle(BrandButtonStyle())
                    }
                    HStack(spacing: 4) {
                        benefit("bolt", title: "loan_quick", caption: "loan_quick_caption")
                        Rectangle().fill(Cars365Style.border).frame(width: 1, height: 44)
                        benefit("percent", title: "loan_rates", caption: "loan_rates_caption")
                        Rectangle().fill(Cars365Style.border).frame(width: 1, height: 44)
                        benefit("verified_user", title: "loan_trusted", caption: "loan_trusted_caption")
                    }
                    NavigationLink { LoanProcessScreen(auth: auth) } label: {
                        AndroidMenuRow(title: AndroidCopy.text("loan_credit_note"), icon: "description", titleSize: 14, titleWeight: .regular).padding(14)
                            .background(Color(hex: 0xFFF1CB), in: RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(SankrantiStyle.gold.opacity(0.45)))
                    }.buttonStyle(.plain)
                    if inventory.cars.contains(where: { $0.status == "published" }) {
                        SankrantiPageHeading(title: AndroidCopy.text("home_available_cars"))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(inventory.cars.filter { $0.status == "published" }) { car in
                                    NavigationLink { CarDetailScreen(car: car, inventory: inventory, auth: auth) } label: { CarRow(car: car, width: 260) }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    AndroidCard {
                        HStack(alignment: .top, spacing: 14) {
                            iconCircle("account_balance", size: 44)
                            VStack(alignment: .leading, spacing: 4) {
                                AndroidLabel(key: "loan_partner_card", size: 16, weight: .semibold)
                                AndroidLabel(key: "loan_partner_body", size: 12).foregroundStyle(Cars365Style.secondary)
                            }
                        }
                    }
                    AndroidCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 12) {
                                iconCircle("phone", size: 48)
                                VStack(alignment: .leading, spacing: 4) {
                                    AndroidLabel(key: "loan_need_help", size: 16, weight: .bold)
                                    AndroidLabel(key: "loan_experts", size: 12)
                                    AndroidLabel(key: "loan_expert_help", size: 12)
                                }
                            }
                            if !checking && !locked {
                                NavigationLink { LoansScreen(auth: auth) } label: {
                                    HStack { MaterialIcon(name: "phone", size: 18); AndroidLabel(key: "loan_callback", size: 16, weight: .semibold); MaterialIcon(name: "arrow_forward", size: 18) }
                                }.buttonStyle(BrandButtonStyle())
                            }
                            Divider()
                            HStack(alignment: .top, spacing: 6) {
                                ForEach(["loan_free_service", "loan_no_charges", "loan_guidance"], id: \.self) { key in
                                    AndroidLabel(key: key, size: 10).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                                }
                            }.foregroundStyle(Cars365Style.green)
                        }
                    }
                }.padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 28)
            }
        }.background(Cars365Style.canvas).toolbar(.hidden, for: .navigationBar)
            .task(id: auth.customer?.id) { await loadStatus() }
            .refreshable { await loadStatus() }
    }
    private func loadStatus() async {
        checking = true; defer { checking = false }
        guard auth.session != nil else { latest = nil; return }
        let owner = auth.customer?.id
        let rows = try? await auth.loanHistory()
        guard !Task.isCancelled, owner == auth.customer?.id else { return }
        latest = rows?.first(where: \.isApplication)
    }
    private func benefit(_ icon: String, title: String, caption: String) -> some View {
        VStack(spacing: 6) {
            iconCircle(icon, size: 34)
            AndroidLabel(key: title, size: 12, weight: .semibold).multilineTextAlignment(.center)
            AndroidLabel(key: caption, size: 10).foregroundStyle(Cars365Style.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity)
    }
    private func iconCircle(_ icon: String, size: CGFloat) -> some View {
        MaterialIcon(name: icon, size: size * 0.5).foregroundStyle(Cars365Style.green)
            .frame(width: size, height: size).background(Color(hex: 0xDDF2E7), in: Circle())
    }
}

struct LoanProcessScreen: View {
    @ObservedObject var auth: AuthStore
    var body: some View {
        VStack(spacing: 0) {
            AndroidHeader(title: AndroidCopy.text("loan_works_title"))
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    AndroidLabel(key: "loan_works_intro", size: 14).foregroundStyle(Cars365Style.secondary)
                    AndroidCard {
                        VStack(alignment: .leading, spacing: 24) {
                            ForEach(1...5, id: \.self) { number in
                                HStack(alignment: .top, spacing: 14) {
                                    Text(String(number)).font(Cars365Style.font(14, .bold)).foregroundStyle(.white).frame(width: 30, height: 30).background(Cars365Style.green, in: Circle())
                                    VStack(alignment: .leading, spacing: 6) {
                                        AndroidLabel(key: "loan_works_s\(number)_title", size: 15, weight: .semibold)
                                        AndroidLabel(key: "loan_works_s\(number)_body", size: 13).foregroundStyle(Cars365Style.secondary)
                                    }
                                }
                            }
                        }
                    }
                    ForEach(["free", "credit"], id: \.self) { kind in
                        AndroidCard { VStack(alignment: .leading, spacing: 6) { AndroidLabel(key: "loan_works_\(kind)_title", size: 15, weight: .semibold); AndroidLabel(key: "loan_works_\(kind)_body", size: 13).foregroundStyle(Cars365Style.secondary) } }
                    }
                    NavigationLink { LoansScreen(auth: auth) } label: { AndroidLabel(key: "loan_works_cta", size: 16, weight: .semibold) }.buttonStyle(BrandButtonStyle())
                }.padding(20)
            }
        }.toolbar(.hidden, for: .navigationBar).background(Cars365Style.surface)
    }
}
