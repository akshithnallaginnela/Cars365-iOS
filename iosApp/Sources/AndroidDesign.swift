import SwiftUI
import UIKit

// Values come from Android ui/theme/{Color,Type,Dimens}.kt.
enum Cars365Style {
    static let green = SankrantiStyle.green
    static let ink = Color(hex: 0x292B23)
    static let secondary = Color(hex: 0x5F625C)
    static let canvas = Color(hex: 0xFFF5E6)
    static let paleGreen = Color(hex: 0xE5F3D5)
    static let softGreen = Color(hex: 0xF3F8E9)
    static let border = Color(hex: 0xE4CDA8)
    static let surface = Color(hex: 0xFFF5E6)

    static func font(_ size: CGFloat = 14, _ weight: Font.Weight = .regular) -> Font {
        .custom("Roboto-Regular", size: size).weight(weight)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

struct AndroidLabel: View {
    let key: String
    var size: CGFloat = 14
    var weight: Font.Weight = .regular
    var body: some View {
        Text(verbatim: AndroidCopy.text(key)).font(Cars365Style.font(size, weight))
    }
}

struct BrandLogo: View {
    var height: CGFloat = 42
    var body: some View {
        Image("cars365_launch_logo").resizable().scaledToFill()
            .frame(width: height * 2.3, height: height).clipped().blendMode(.multiply)
            .accessibilityLabel("CARS 365 logo")
    }
}

struct MaterialIcon: View {
    let name: String
    var size: CGFloat = 24
    var body: some View {
        if let value = Self.glyphs[name], let scalar = UnicodeScalar(value) {
            Text(String(scalar)).font(.custom("MaterialIcons-Regular", fixedSize: size))
                .accessibilityHidden(true)
        } else {
            Image(systemName: name).font(.system(size: size)).accessibilityHidden(true)
        }
    }
    private static let glyphs: [String: UInt32] = [
        "home": 0xe88a, "search": 0xe8b6, "sell": 0xf05b, "account_balance": 0xe84f,
        "person": 0xe7fd, "location_on": 0xe0c8, "favorite": 0xe87d, "favorite_border": 0xe87e,
        "notifications_none": 0xe7f5, "arrow_back": 0xe5c4, "arrow_forward": 0xe5c8,
        "keyboard_arrow_right": 0xe315, "arrow_drop_down": 0xe5c5, "close": 0xe5cd,
        "filter_list": 0xe152, "sort": 0xe164, "timer": 0xe425, "settings": 0xe8b8,
        "description": 0xe873, "info": 0xe88e, "lock": 0xe897, "verified_user": 0xe8e8,
        "delete_outline": 0xe92e, "question_answer": 0xe8af, "help_outline": 0xe8fd,
        "phone": 0xe0cd, "check_circle": 0xe86c, "chevron_right": 0xe5cc,
        "directions_car": 0xe531, "bolt": 0xea0b, "percent": 0xeb58,
        "logout": 0xe9ba, "edit": 0xe3c9, "camera_alt": 0xe3b0,
        "mail_outline": 0xe0e1, "share": 0xe80d, "speed": 0xe9e4,
        "local_gas_station": 0xe546, "check": 0xe5ca, "expand_more": 0xe5cf,
        "groups": 0xf233, "trending_up": 0xe8e5, "account_balance_wallet": 0xe850, "gavel": 0xe90e
    ]
}

struct BrandTopBar: View {
    @ObservedObject var auth: AuthStore
    var inventory: InventoryStore? = nil
    var showActions = true
    @AppStorage("app.language") private var language = "en"
    var body: some View {
        VStack(spacing: 0) {
        HStack(spacing: 3) {
            BrandLogo(height: 36)
            NavigationLink { LocationScreen(auth: auth) } label: {
                HStack(spacing: 4) {
                    MaterialIcon(name: "location_on", size: 16).foregroundStyle(Cars365Style.green)
                    Text(auth.customer?.city?.isEmpty == false ? auth.customer!.city! : "Hyderabad")
                        .font(Cars365Style.font(14, .medium)).lineLimit(1).minimumScaleFactor(0.85)
                    MaterialIcon(name: "arrow_drop_down", size: 20).foregroundStyle(Cars365Style.green)
                }.frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 48)
            }.buttonStyle(.plain).accessibilityLabel("Change city")
            Menu {
                Button("English") { language = "en" }
                Button("हिन्दी") { language = "hi" }
                Button("తెలుగు") { language = "te" }
            } label: {
                HStack(spacing: 2) {
                    Text("अ").font(Cars365Style.font(15, .bold))
                    MaterialIcon(name: "arrow_drop_down", size: 16)
                }.padding(.horizontal, 7).padding(.vertical, 4)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Cars365Style.border))
                    .frame(minHeight: 48)
            }.accessibilityLabel("Change language")
            if showActions, let inventory {
                NavigationLink { SavedCarsScreen(auth: auth, inventory: inventory) } label: {
                    MaterialIcon(name: "favorite_border", size: 21).frame(width: 44, height: 48)
                }.accessibilityLabel("Saved cars")
                NavigationLink { NotificationsScreen(auth: auth) } label: {
                    MaterialIcon(name: "notifications_none", size: 21).frame(width: 44, height: 48)
                }.accessibilityLabel("Notifications")
            }
        }
        .foregroundStyle(Cars365Style.ink).padding(.horizontal, 12)
        .frame(height: 56)
        SankrantiGarland()
        }
        .background(SankrantiStyle.cream)
    }
}

struct AndroidHeader: View {
    let title: String
    var showBack = true
    var onBack: (() -> Void)? = nil
    var background: Color = .white
    var contentColor = Cars365Style.ink
    var height: CGFloat = 56
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        HStack(spacing: 4) {
            if showBack {
                Button { if let onBack { onBack() } else { dismiss() } } label: {
                    MaterialIcon(name: "arrow_back").frame(width: 48, height: 48)
                }.accessibilityLabel("Navigate back")
            }
            Text(LocalizedStringKey(title)).font(Cars365Style.font(18, .bold))
            Spacer()
        }.padding(.horizontal, showBack ? 8 : 16).frame(height: height)
            .foregroundStyle(contentColor).background(background.ignoresSafeArea(edges: .top))
    }
}

struct AndroidForm<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16, content: content).padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
        }.background(Cars365Style.surface).textFieldStyle(BrandFieldStyle())
            .font(Cars365Style.font(14)).scrollDismissesKeyboard(.interactively)
    }
}

struct AndroidSection<Content: View>: View {
    let title: String?
    @ViewBuilder let content: () -> Content
    init(_ title: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.content = content
    }
    var body: some View {
        AndroidCard {
            VStack(alignment: .leading, spacing: 12) {
                if let title { Text(LocalizedStringKey(title)).font(Cars365Style.font(16, .semibold)) }
                content()
            }
        }
    }
}

private struct AndroidPageTitle: ViewModifier {
    let title: String
    func body(content: Content) -> some View {
        content.toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) { AndroidHeader(title: title) }
    }
}

extension View {
    func androidPageTitle(_ title: String) -> some View { modifier(AndroidPageTitle(title: title)) }
}

struct BrandButtonStyle: ButtonStyle {
    var outlined = false
    var radius: CGFloat = 28
    var disabledColor: Color? = nil
    var disabledText: Color? = nil
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(Cars365Style.font(16, .semibold))
            .frame(maxWidth: .infinity).frame(minHeight: 52)
            .foregroundStyle(outlined ? Cars365Style.green : enabled ? .white : disabledText ?? .white)
            .background(outlined ? Color.white : enabled ? Cars365Style.green : disabledColor ?? Cars365Style.green.opacity(0.45), in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(outlined ? Cars365Style.green : .clear))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct BrandFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration.font(Cars365Style.font(16)).padding(.horizontal, 14).frame(minHeight: 56)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Cars365Style.border))
    }
}

struct AndroidCard<Content: View>: View {
    var padding: CGFloat = 16
    var radius: CGFloat = 16
    var elevation: CGFloat = 0
    @ViewBuilder let content: () -> Content
    var body: some View {
        content().padding(padding).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xFFF9EF), in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Cars365Style.border, lineWidth: elevation > 0 ? 0 : 1))
            .compositingGroup()
            .shadow(color: .black.opacity(elevation > 0 ? 0.16 : 0), radius: elevation * 1.5, x: 0, y: elevation)
    }
}

struct AndroidMenuRow: View {
    let title: String
    var subtitle: String? = nil
    let icon: String
    var tint = Cars365Style.green
    var fill = Cars365Style.paleGreen
    var titleSize: CGFloat = 15
    var titleWeight: Font.Weight = .semibold
    var body: some View {
        HStack(spacing: 12) {
            MaterialIcon(name: icon, size: 21).foregroundStyle(tint)
                .frame(width: 38, height: 38).background(fill, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(Cars365Style.font(titleSize, titleWeight))
                if let subtitle { Text(subtitle).font(Cars365Style.font(12)).foregroundStyle(Cars365Style.secondary) }
            }
            Spacer(minLength: 4)
            MaterialIcon(name: "chevron_right", size: 13).foregroundStyle(Color(hex: 0x94A3B8))
        }.foregroundStyle(Cars365Style.ink).frame(minHeight: 66).contentShape(Rectangle())
    }
}

struct AndroidBanner: View {
    let slot: String
    let fallback: String
    @ObservedObject private var dealer = DealerStore.shared
    var body: some View {
        Group {
            if let url = dealer.media.first(where: { $0.slot == slot }).flatMap({ URL(string: $0.url) }) {
                AsyncImage(url: url) { image in image.resizable().scaledToFit() }
                    placeholder: { Image(fallback).resizable().scaledToFit() }
            } else { Image(fallback).resizable().scaledToFit() }
        }.aspectRatio(3, contentMode: .fit)
    }
}

let androidCarBrands = ["Tata", "Maruti Suzuki", "Mahindra", "Hyundai", "Toyota", "Kia", "Skoda", "MG", "BMW", "Renault", "Honda", "Mercedes", "Volkswagen", "Land Rover", "Audi", "Nissan", "Citroen", "BYD", "VinFast", "Volvo", "Lexus", "Jaguar", "Force Motors", "Ford"]

struct AndroidBrandRail: View {
    @Binding var selection: Set<String>
    var brands = androidCarBrands
    var singleSelection = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(brands, id: \.self) { brand in
                    let selected = selection.contains(brand)
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                            if selected { selection.remove(brand) }
                            else if singleSelection { selection = [brand] }
                            else { selection.insert(brand) }
                        }
                    } label: {
                        VStack(spacing: 4) {
                            ZStack(alignment: .topTrailing) {
                                Image(brandAsset(brand)).resizable().scaledToFit().padding(4).frame(width: 54, height: 54)
                                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? SankrantiStyle.gold : Cars365Style.border, lineWidth: selected ? 2 : 1))
                                if selected {
                                    MaterialIcon(name: "check", size: 9).foregroundStyle(.white).frame(width: 13, height: 13)
                                        .background(Cars365Style.green, in: Circle()).padding(3)
                                }
                            }
                            Text(brand).font(Cars365Style.font(11, selected ? .bold : .medium))
                                .foregroundStyle(selected ? Cars365Style.green : Cars365Style.ink)
                                .multilineTextAlignment(.center).lineLimit(2).frame(width: 54, height: 26, alignment: .top)
                        }.padding(2).frame(width: 68)
                    }.buttonStyle(.plain).accessibilityLabel(brand)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }
}
