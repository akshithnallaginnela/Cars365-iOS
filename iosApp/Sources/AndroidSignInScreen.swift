import SwiftUI
import UIKit

struct SignInScreen: View {
    @ObservedObject var auth: AuthStore
    var canDismiss = true
    let onDone: () -> Void
    @State private var phone = ""
    @State private var code = ""
    @State private var challenge: OtpChallenge?
    @State private var busy = false
    @State private var errorMessage: String?
    @State private var resendRemaining = 0
    @State private var completingProfile = false
    @State private var registrationName = ""
    @State private var registrationEmail = ""
    @State private var preferredBrands: Set<String> = ["Maruti Suzuki"]
    @FocusState private var codeFocused: Bool
    private var validPhone: Bool { phone.count == 10 && phone.first.map { "6789".contains($0) } == true }
    private let brands = ["Maruti Suzuki", "Hyundai", "Honda", "Tata", "Toyota", "Kia", "Mahindra", "Skoda", "Volkswagen"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if completingProfile { registration }
                    else if challenge != nil { verification }
                    else { mobileEntry }
                    if let errorMessage {
                        Text(errorMessage).font(Cars365Style.font(13)).foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(24)
                    }
                }
            }
            .background(completingProfile || challenge != nil ? Color(hex: 0xF9FAF9) : .white)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if canDismiss {
                    HStack { Spacer(); Button("Close", action: onDone).font(Cars365Style.font(14, .medium)).frame(minHeight: 44) }
                        .padding(.horizontal, 20).background(Color.white)
                }
            }
            .task(id: resendRemaining) {
                guard resendRemaining > 0 else { return }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if !Task.isCancelled { resendRemaining -= 1 }
            }
            .onAppear {
                if auth.session != nil && auth.customer?.profileComplete == false {
                    completingProfile = true
                    registrationName = auth.customer?.name ?? ""
                    registrationEmail = auth.customer?.email ?? ""
                }
            }
        }.tint(Cars365Style.green).font(Cars365Style.font()).preferredColorScheme(.light)
    }

    private var mobileEntry: some View {
        VStack(spacing: 0) {
            Image("login_welcome_founder_new_logo").resizable().scaledToFill()
                .frame(maxWidth: .infinity).frame(height: 430).clipped()
                .overlay(alignment: .bottom) { LinearGradient(colors: [.white.opacity(0), .white], startPoint: .top, endPoint: .bottom).frame(height: 72) }
            VStack(spacing: 0) {
                Capsule().fill(Color(hex: 0xDDE3EA)).frame(width: 48, height: 4)
                AndroidLabel(key: "enter_mobile_number", size: 22, weight: .bold).multilineTextAlignment(.center).padding(.top, 20)
                AndroidLabel(key: "verification_code_intro", size: 14).foregroundStyle(Cars365Style.secondary).multilineTextAlignment(.center).padding(.top, 6)
                HStack(spacing: 8) {
                    Text("🇮🇳").font(.system(size: 20))
                    Text("+91").font(Cars365Style.font(16, .bold))
                    MaterialIcon(name: "arrow_drop_down", size: 20)
                    Rectangle().fill(Cars365Style.border).frame(width: 1, height: 24)
                    TextField("10-digit mobile number", text: $phone)
                        .keyboardType(.phonePad).textContentType(.telephoneNumber).font(Cars365Style.font(16))
                        .onChange(of: phone) { phone = String($0.filter { "0123456789".contains($0) }.prefix(10)) }
                }.padding(.horizontal, 14).frame(height: 56)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(phone.isEmpty ? Cars365Style.border : Cars365Style.green))
                    .padding(.top, 22)
                Button { Task { await sendCode() } } label: {
                    HStack { Spacer(); AndroidLabel(key: "action_continue", size: 16, weight: .bold); if busy { ProgressView().tint(.white) } else { MaterialIcon(name: "arrow_forward", size: 20) }; Spacer() }
                }.buttonStyle(BrandButtonStyle()).disabled(!validPhone || busy).padding(.top, 16).accessibilityIdentifier("auth.send")
                HStack(spacing: 10) {
                    MaterialIcon(name: "verified_user", size: 28).foregroundStyle(Cars365Style.green)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Secure verification").font(Cars365Style.font(14, .semibold))
                        Text("Your number is safe with us").font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary)
                    }
                }.padding(.top, 22)
                legalText.padding(.top, 24).padding(.bottom, 12)
            }.padding(.horizontal, 24).padding(.vertical, 20)
                .background(Color.white, in: UnevenRoundedRectangleCompat(radius: 32))
                .padding(.top, -24)
        }
    }

    private var verification: some View {
        VStack(alignment: .leading, spacing: 24) {
            ZStack(alignment: .topLeading) {
                Image("bg_otp_car").resizable().scaledToFill().frame(width: 220, height: 220).clipped()
                    .overlay(LinearGradient(colors: [Color(hex: 0xF9FAF9), .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                VStack(alignment: .leading, spacing: 16) {
                    Button { challenge = nil; code = ""; errorMessage = nil } label: {
                        MaterialIcon(name: "arrow_back", size: 24).frame(width: 42, height: 42).background(.white, in: Circle())
                    }.accessibilityLabel("Change number")
                    BrandLogo(height: 44)
                    Text("Enter OTP").font(Cars365Style.font(24, .bold))
                    AndroidLabel(key: "enter_otp_code", size: 14).foregroundStyle(Cars365Style.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 220)
            AndroidCard(padding: 20) {
                VStack(spacing: 18) {
                    HStack {
                        Text("+91 \(phone)").font(Cars365Style.font(16, .semibold))
                        Button("Edit") { challenge = nil; code = ""; errorMessage = nil }.font(Cars365Style.font(13, .semibold))
                    }
                    ZStack {
                        HStack(spacing: 12) {
                            ForEach(0..<4) { index in
                                Text(code.count > index ? String(Array(code)[index]) : "")
                                    .font(Cars365Style.font(24, .bold)).frame(maxWidth: .infinity).frame(height: 58)
                                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(code.count == index ? Cars365Style.green : Cars365Style.border))
                            }
                        }.contentShape(Rectangle()).onTapGesture { codeFocused = true }.accessibilityHidden(true)
                        TextField("Verification code", text: $code).keyboardType(.numberPad).textContentType(.oneTimeCode)
                            .focused($codeFocused).opacity(0.02).frame(height: 58)
                            .onChange(of: code) { code = String($0.filter { "0123456789".contains($0) }.prefix(4)) }
                    }
                    Button { Task { await verifyCode() } } label: {
                        HStack { AndroidLabel(key: "verify_and_continue", size: 16, weight: .semibold); if busy { ProgressView().tint(.white) } }
                    }.buttonStyle(BrandButtonStyle()).disabled(code.count != 4 || busy)
                    Button(resendRemaining > 0 ? "Resend in \(resendRemaining)s" : AndroidCopy.text("resend_otp")) { Task { await resendCode() } }
                        .font(Cars365Style.font(14, .medium)).disabled(resendRemaining > 0 || busy)
                }
            }
            legalText
        }.padding(20)
    }

    private var registration: some View {
        VStack(alignment: .leading, spacing: 20) {
            ZStack(alignment: .leading) {
                Image("bg_reg_car").resizable().scaledToFill().frame(width: 200, height: 200).clipped().opacity(0.45).frame(maxWidth: .infinity, alignment: .trailing)
                VStack(alignment: .leading, spacing: 12) {
                    BrandLogo(height: 48)
                    Text("Complete your profile").font(Cars365Style.font(24, .bold))
                    Text("Let's get to know you better.").font(Cars365Style.font(14)).foregroundStyle(Cars365Style.secondary)
                }
            }.frame(height: 200)
            AndroidCard {
                VStack(alignment: .leading, spacing: 12) {
                    AndroidLabel(key: "full_name_label", size: 14, weight: .semibold)
                    TextField(AndroidCopy.text("profile_name_hint"), text: $registrationName).textContentType(.name).textFieldStyle(BrandFieldStyle())
                    AndroidLabel(key: "email_address_label", size: 14, weight: .semibold)
                    TextField("Email address (optional)", text: $registrationEmail).keyboardType(.emailAddress).textContentType(.emailAddress).textInputAutocapitalization(.never).textFieldStyle(BrandFieldStyle())
                }
            }
            AndroidCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack { Text("Preferred brands").font(Cars365Style.font(16, .bold)); Spacer(); Text("Select up to 3").font(Cars365Style.font(11)).foregroundStyle(Cars365Style.green) }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                        ForEach(brands, id: \.self) { brand in
                            Button {
                                if preferredBrands.contains(brand) { preferredBrands.remove(brand) }
                                else if preferredBrands.count < 3 { preferredBrands.insert(brand) }
                            } label: {
                                VStack(spacing: 5) {
                                    Image(brandAsset(brand)).resizable().scaledToFit().frame(height: 34)
                                    Text(brand).font(Cars365Style.font(10, .medium)).lineLimit(1)
                                }.frame(maxWidth: .infinity).padding(8)
                                    .background(preferredBrands.contains(brand) ? Cars365Style.softGreen : .white, in: RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(preferredBrands.contains(brand) ? Cars365Style.green : Cars365Style.border))
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
            Button { Task { await saveRegistration() } } label: { AndroidLabel(key: "action_continue", size: 16, weight: .semibold) }
                .buttonStyle(BrandButtonStyle()).disabled(auth.isBusy || registrationName.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || !validEmail)
            AndroidLabel(key: "profile_safe", size: 12).foregroundStyle(Cars365Style.secondary).frame(maxWidth: .infinity)
        }.padding(20)
    }

    private var legalText: some View {
        Text("By continuing, you agree to our [Terms & Conditions](https://cars365.co/terms/) and [Privacy Policy](https://cars365.co/privacy/).")
            .font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
    private var validEmail: Bool {
        let value = registrationEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty || (value.count <= 320 && value.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil)
    }
    private func sendCode() async {
        guard validPhone, !busy else { return }
        busy = true; defer { busy = false }
        do { challenge = try await auth.send(phone: phone); resendRemaining = challenge?.resendAfterSeconds ?? 30; errorMessage = nil }
        catch { errorMessage = error.localizedDescription }
    }
    private func verifyCode() async {
        guard let challenge, code.count == 4, !busy else { return }
        busy = true; defer { busy = false }
        do {
            try await auth.verify(challengeId: challenge.challengeId, code: code)
            if auth.customer?.profileComplete == true { onDone() }
            else { completingProfile = true }
        } catch { code = ""; errorMessage = error.localizedDescription }
    }
    private func resendCode() async {
        guard let challenge, resendRemaining == 0, !busy else { return }
        busy = true; defer { busy = false }
        do { let value = try await auth.resend(challengeId: challenge.challengeId); self.challenge = value; resendRemaining = value.resendAfterSeconds ?? 30; code = ""; errorMessage = nil }
        catch { errorMessage = error.localizedDescription }
    }
    private func saveRegistration() async {
        if await auth.saveProfile(name: registrationName.trimmingCharacters(in: .whitespacesAndNewlines), email: registrationEmail.trimmingCharacters(in: .whitespacesAndNewlines), city: auth.customer?.city ?? "") {
            UserDefaults.standard.set(preferredBrands.sorted(), forKey: "preferredBrands")
            onDone()
        } else { errorMessage = auth.errorMessage }
    }
}

// Top-only rounded corners without raising the iOS 16 deployment target.
private struct UnevenRoundedRectangleCompat: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(roundedRect: rect, byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: radius, height: radius)).cgPath)
    }
}

