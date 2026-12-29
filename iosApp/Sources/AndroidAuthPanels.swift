import SwiftUI

struct AndroidOTPPanel: View {
    let phone: String
    @Binding var code: String
    let remaining: Int
    let busy: Bool
    let onBack: () -> Void
    let onResend: () -> Void
    @FocusState private var focused: Bool
    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .leading) {
                Image("bg_otp_car").resizable().scaledToFill().frame(width: 220, height: focused ? 240 : 310).clipped()
                    .overlay(LinearGradient(stops: [.init(color: SankrantiStyle.cream, location: 0), .init(color: .clear, location: 0.45)], startPoint: .leading, endPoint: .trailing))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                VStack(alignment: .leading, spacing: focused ? 6 : 8) {
                    Button(action: onBack) { MaterialIcon(name: "arrow_back").frame(width: focused ? 36 : 42, height: focused ? 36 : 42).background(SankrantiStyle.cream, in: Circle()).shadow(color: SankrantiStyle.maroon.opacity(0.12), radius: 4, y: 2) }.accessibilityLabel("Change number")
                    HStack(spacing: 8) {
                        BrandLogo(height: focused ? 36 : 44)
                        SankrantiFloatingKite(size: 16, variant: 1).frame(width: 20, height: 27)
                    }
                    (Text("Verify your\n").foregroundColor(SankrantiStyle.maroon) + Text("number").foregroundColor(SankrantiStyle.green)).font(Cars365Style.font(focused ? 24 : 26, .heavy))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Enter the 4-digit code sent to").font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary)
                        Text("+91 \(phone)").font(Cars365Style.font(13, .bold))
                    }
                    Button(action: onBack) {
                        HStack(spacing: 6) { MaterialIcon(name: "edit", size: 15); Text("Change number").font(Cars365Style.font(12, .semibold)); MaterialIcon(name: "chevron_right", size: 15) }
                            .padding(.horizontal, 10).frame(height: 32).background(Cars365Style.paleGreen, in: Capsule())
                    }.buttonStyle(.plain)
                }.padding(.leading, 20).padding(.vertical, 8)
            }.frame(height: focused ? 240 : 310)
            AndroidCard(padding: 20, radius: 24, elevation: 4) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        MaterialIcon(name: "question_answer", size: 22).foregroundStyle(Cars365Style.green).frame(width: 42, height: 42).background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            AndroidLabel(key: "verification_code", size: 16, weight: .bold)
                            AndroidLabel(key: "enter_otp_code", size: 12).foregroundStyle(Cars365Style.secondary)
                        }
                    }
                    ZStack {
                        HStack(spacing: 14) {
                            ForEach(0..<4) { index in
                                Text(code.count > index ? String(Array(code)[index]) : "").font(Cars365Style.font(24, .bold))
                                    .frame(maxWidth: .infinity).frame(height: 64)
                                    .background(code.count == index ? Cars365Style.softGreen : Color(hex: 0xFFFCF5), in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(code.count == index ? Cars365Style.green : Cars365Style.border, lineWidth: code.count == index ? 1.5 : 1))
                            }
                        }.accessibilityHidden(true)
                        TextField("Verification code", text: $code).keyboardType(.numberPad).textContentType(.oneTimeCode)
                            .focused($focused).opacity(0.02).frame(height: 64)
                            .onChange(of: code) { code = String($0.filter { "0123456789".contains($0) }.prefix(4)) }
                    }.contentShape(Rectangle()).onTapGesture { focused = true }
                    if remaining > 0 {
                        HStack(spacing: 6) { Image(systemName: "clock"); Text("Resend code in"); Text("\(remaining)s").bold().foregroundStyle(Cars365Style.green) }.font(Cars365Style.font(13)).foregroundStyle(Cars365Style.secondary)
                    } else { Button(AndroidCopy.text("resend_otp"), action: onResend).font(Cars365Style.font(13, .semibold)).disabled(busy) }
                }
            }.padding(.horizontal, 16).padding(.top, -6)
        }.task { focused = true }
    }
}

struct AndroidRegistrationPanel: View {
    @Binding var name: String
    @Binding var email: String
    @Binding var preferred: Set<String>
    let canSubmit: Bool
    let busy: Bool
    let onContinue: () -> Void
    let onBack: () -> Void
    private let brands = ["Maruti Suzuki", "Hyundai", "Honda", "Tata", "Toyota", "Kia", "Mahindra", "Skoda", "Volkswagen"]
    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .leading) {
                Image("bg_reg_car").resizable().scaledToFill().frame(width: 220, height: 280).clipped()
                    .overlay(LinearGradient(colors: [SankrantiStyle.cream, .clear], startPoint: .leading, endPoint: .trailing)).frame(maxWidth: .infinity, alignment: .trailing)
                VStack(alignment: .leading, spacing: 8) {
                    Button(action: onBack) {
                        MaterialIcon(name: "arrow_back", size: 20).frame(width: 42, height: 42).background(SankrantiStyle.cream, in: Circle())
                            .compositingGroup().shadow(color: SankrantiStyle.maroon.opacity(0.12), radius: 4, y: 2)
                    }.buttonStyle(.plain).disabled(busy).accessibilityLabel("Back to mobile number").accessibilityIdentifier("auth.registration.back")
                    HStack(spacing: 8) {
                        BrandLogo(height: 44)
                        SankrantiFloatingKite(size: 16, variant: 2).frame(width: 20, height: 27)
                    }
                    (Text("Complete\nYour ").foregroundColor(SankrantiStyle.maroon) + Text("Profile").foregroundColor(Cars365Style.green)).font(Cars365Style.font(28, .bold))
                    AndroidLabel(key: "personalize_experience", size: 14).foregroundStyle(Cars365Style.secondary).frame(width: 180, alignment: .leading)
                }.padding(.leading, 20).frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 280)
            AndroidCard(padding: 16, radius: 24, elevation: 4) {
                VStack(spacing: 14) {
                    registrationField("person", title: "full_name", hint: "profile_name_hint", value: $name, email: false)
                    Divider()
                    registrationField("mail_outline", title: "email_address", hint: "email_hint", value: $email, email: true)
                }
            }.padding(.horizontal, 16).padding(.top, 4)
            AndroidCard(padding: 16, radius: 24, elevation: 4) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        MaterialIcon(name: "directions_car", size: 20).foregroundStyle(Cars365Style.green).frame(width: 38, height: 38).background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Which brands do you prefer?").font(Cars365Style.font(14, .bold)).fixedSize(horizontal: false, vertical: true)
                            Text("Choose the brands you're most interested in").font(Cars365Style.font(11)).foregroundStyle(Cars365Style.secondary)
                        }
                        Spacer(minLength: 0)
                        Text("Select up to 3").font(Cars365Style.font(10.5, .semibold)).foregroundStyle(Cars365Style.green).padding(.horizontal, 8).padding(.vertical, 4).fixedSize().background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 12))
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                        ForEach(brands, id: \.self) { brand in
                            let selected = preferred.contains(brand)
                            Button {
                                if selected { preferred.remove(brand) } else if preferred.count < 3 { preferred.insert(brand) }
                            } label: {
                                VStack(spacing: 10) {
                                    Image(brandAsset(brand)).resizable().scaledToFit().frame(height: 30)
                                    Text(brand).font(Cars365Style.font(11, selected ? .bold : .medium)).lineLimit(1)
                                }.frame(maxWidth: .infinity).frame(height: 76)
                                    .background(selected ? Cars365Style.paleGreen : SankrantiStyle.cream, in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Cars365Style.green : Cars365Style.border, lineWidth: selected ? 1.8 : 1))
                                    .overlay(alignment: .topTrailing) { if selected { MaterialIcon(name: "check", size: 11).foregroundStyle(.white).frame(width: 16, height: 16).background(Cars365Style.green, in: Circle()).padding(6) } }
                            }.buttonStyle(.plain).accessibilityLabel(brand).accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                }
            }.padding(.horizontal, 16).padding(.top, 14)
            Button(action: onContinue) {
                ZStack { AndroidLabel(key: "action_continue", size: 16, weight: .bold); HStack { Spacer(); if busy { ProgressView() } else { MaterialIcon(name: "arrow_forward", size: 22) } }.padding(.horizontal, 16) }
            }.buttonStyle(BrandButtonStyle(radius: 14)).disabled(busy || !canSubmit).padding(.horizontal, 16).padding(.top, 16)
            AndroidLabel(key: "profile_safe", size: 12).foregroundStyle(Cars365Style.secondary).padding(.top, 14).padding(.bottom, 20)
        }
    }
    private func registrationField(_ icon: String, title: String, hint: String, value: Binding<String>, email: Bool) -> some View {
        HStack(spacing: 14) {
            MaterialIcon(name: icon, size: 22).foregroundStyle(Cars365Style.green).frame(width: 38, height: 38).background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 8) {
                AndroidLabel(key: title, size: 14, weight: .semibold)
                TextField(email ? "We'll keep you updated" : AndroidCopy.text(hint), text: value).font(Cars365Style.font(14)).keyboardType(email ? .emailAddress : .default)
                    .textContentType(email ? .emailAddress : .name).textInputAutocapitalization(email ? .never : .words)
            }
        }.frame(minHeight: 58)
    }
}

