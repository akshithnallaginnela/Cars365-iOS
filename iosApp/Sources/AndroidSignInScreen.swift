import SwiftUI
import UIKit

struct SignInScreen: View {
    @ObservedObject var auth: AuthStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
    private var validPhone: Bool { phone.count == 10 && phone.first.map { "6789".contains($0) } == true }
    private var heroHeight: CGFloat { min(390, max(330, UIScreen.main.bounds.width * 0.94)) }
    init(auth: AuthStore, canDismiss: Bool = true, onDone: @escaping () -> Void) {
        self.auth = auth; self.canDismiss = canDismiss; self.onDone = onDone
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--ui-otp-capture") {
            // Layout-only fixture; the server cannot verify this nonexistent challenge.
            _phone = State(initialValue: "6000000000")
            _challenge = State(initialValue: OtpChallenge(challengeId: "00000000-0000-4000-8000-000000000001", resendAfterSeconds: 30))
            _resendRemaining = State(initialValue: 30)
        }
        if arguments.contains("--ui-registration-capture") { _completingProfile = State(initialValue: true) }
        #endif
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if completingProfile { registration.transition(.opacity) }
                    else if challenge != nil { verification.transition(.opacity) }
                    else { mobileEntry.transition(.opacity) }
                    if let errorMessage {
                        Text(errorMessage).font(Cars365Style.font(13)).foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(24)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .clipped()
            .background(SankrantiStyle.cream)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if canDismiss {
                    HStack { Spacer(); Button("Close", action: onDone).font(Cars365Style.font(14, .medium)).frame(minHeight: 44) }
                        .padding(.horizontal, 20).background(SankrantiStyle.cream)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if challenge != nil && !completingProfile {
                    Button { Task { await verifyCode() } } label: {
                        ZStack { AndroidLabel(key: "verify_and_continue", size: 16, weight: .bold); HStack { Spacer(); if busy { ProgressView() } else { MaterialIcon(name: "arrow_forward", size: 22) } }.padding(.horizontal, 16) }
                    }.buttonStyle(BrandButtonStyle(radius: 14, disabledColor: Color(hex: 0xE4E9E6), disabledText: Color(hex: 0x7B8982)))
                        .disabled(code.count != 4 || busy).accessibilityIdentifier("auth.verify")
                        .padding(16).background(SankrantiStyle.cream)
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
            GeometryReader { geometry in
                Image("login_welcome_founder_new_logo").resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: heroHeight, alignment: .top).clipped()
                    .accessibilityLabel("CARS 365 welcome").accessibilityIdentifier("auth.hero")
                    .overlay(alignment: .top) {
                        LinearGradient(stops: [
                            .init(color: SankrantiStyle.cream, location: 0),
                            .init(color: SankrantiStyle.cream, location: 0.68),
                            .init(color: SankrantiStyle.cream.opacity(0), location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                        .frame(height: min(160, geometry.size.width * 0.41))
                    }
                    .overlay(alignment: .top) { SankrantiGarland() }
                    .overlay(alignment: .topLeading) {
                        let scale = geometry.size.width / 390
                        SankrantiBrandLogo(height: min(57, 52 * scale))
                            .padding(.leading, 20 * scale).padding(.top, 42 * scale)
                    }
                    .overlay(alignment: .bottom) { LinearGradient(colors: [SankrantiStyle.cream.opacity(0), SankrantiStyle.cream], startPoint: .top, endPoint: .bottom).frame(height: 66) }
            }.frame(height: heroHeight)
            VStack(spacing: 0) {
                Capsule().fill(SankrantiStyle.gold).frame(width: 48, height: 4)
                HStack(spacing: 7) {
                    Text("Happy Sankranti").font(.system(size: 16, weight: .semibold, design: .serif)).foregroundStyle(SankrantiStyle.maroon)
                    SankrantiFloatingKite(size: 17, variant: 1).frame(width: 22, height: 26)
                }.padding(.top, 10).accessibilityElement(children: .combine)
                AndroidLabel(key: "enter_mobile_number", size: 22, weight: .bold).foregroundStyle(SankrantiStyle.green).multilineTextAlignment(.center).padding(.top, 8)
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
                    .background(Color(hex: 0xFFFBF2), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(phone.isEmpty ? SankrantiStyle.gold.opacity(0.65) : Cars365Style.green))
                    .padding(.top, 20)
                Button { Task { await sendCode() } } label: {
                    ZStack { AndroidLabel(key: "action_continue", size: 16, weight: .bold); HStack { Spacer(); if busy { ProgressView() } else { MaterialIcon(name: "arrow_forward", size: 22) } }.padding(.horizontal, 16) }
                }.buttonStyle(BrandButtonStyle(radius: 14, disabledColor: Color(hex: 0xE4E9E6), disabledText: Color(hex: 0x7B8982))).disabled(!validPhone || busy).padding(.top, 16).accessibilityIdentifier("auth.send")
                HStack(spacing: 10) {
                    MaterialIcon(name: "verified_user", size: 28).foregroundStyle(Cars365Style.green)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Secure verification").font(Cars365Style.font(14, .semibold))
                        Text("Your number is safe with us").font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary)
                    }
                }.padding(.top, 22)
                legalText.padding(.top, 24).padding(.bottom, 12)
            }.padding(.horizontal, 24).padding(.vertical, 20)
                .background(SankrantiStyle.cream, in: UnevenRoundedRectangleCompat(radius: 32))
                .shadow(color: SankrantiStyle.maroon.opacity(0.08), radius: 12, y: -3)
                .padding(.top, -24)
        }
    }

    private var verification: some View {
        AndroidOTPPanel(phone: phone, code: $code, remaining: resendRemaining, busy: busy,
            onBack: { withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) { challenge = nil }; code = ""; errorMessage = nil },
            onResend: { Task { await resendCode() } })
    }
    private var registration: some View {
        AndroidRegistrationPanel(name: $registrationName, email: $registrationEmail, preferred: $preferredBrands,
            canSubmit: registrationName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 && validEmail,
            busy: auth.isBusy, onContinue: { Task { await saveRegistration() } }, onBack: {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) { completingProfile = false; challenge = nil }; code = ""; errorMessage = nil
                registrationName = ""; registrationEmail = ""; preferredBrands = ["Maruti Suzuki"]
            })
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
        do {
            let value = try await auth.send(phone: phone)
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) { challenge = value }
            resendRemaining = value.resendAfterSeconds ?? 30; errorMessage = nil
        }
        catch { errorMessage = error.localizedDescription }
    }
    private func verifyCode() async {
        guard let challenge, code.count == 4, !busy else { return }
        busy = true; defer { busy = false }
        do {
            try await auth.verify(challengeId: challenge.challengeId, code: code)
            if auth.customer?.profileComplete == true { onDone() }
            else {
                registrationName = auth.customer?.name ?? ""; registrationEmail = auth.customer?.email ?? ""
                preferredBrands = ["Maruti Suzuki"]
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) { completingProfile = true }
            }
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

