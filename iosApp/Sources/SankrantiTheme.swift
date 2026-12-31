import SwiftUI

enum SankrantiStyle {
    static let cream = Color(hex: 0xFFF8EC)
    static let green = Color(hex: 0x086B32)
    static let gold = Color(hex: 0xEDA51A)
    static let maroon = Color(hex: 0x7B2030)
    static let paleGold = Color(hex: 0xFFF0C9)
}

struct SankrantiGarland: View {
    var body: some View {
        GeometryReader { geometry in
            let count = max(3, Int(geometry.size.width / 76))
            let step = geometry.size.width / CGFloat(count)
            ZStack(alignment: .topLeading) {
                Path { path in
                    for index in 0..<count {
                        let start = CGFloat(index) * step
                        path.move(to: CGPoint(x: start, y: 5))
                        path.addQuadCurve(to: CGPoint(x: start + step, y: 5), control: CGPoint(x: start + step / 2, y: 29))
                    }
                }.stroke(SankrantiStyle.gold, lineWidth: 2)
                ForEach(0..<(count * 8), id: \.self) { index in
                    let fraction = CGFloat(index % 8) / 8
                    let swag = CGFloat(index / 8)
                    ZStack {
                        ForEach(0..<5, id: \.self) { petal in
                            Circle().fill(index.isMultiple(of: 3) ? Color(hex: 0xF27D0C) : SankrantiStyle.gold)
                                .frame(width: 3.5, height: 3.5)
                                .offset(y: -2.6).rotationEffect(.degrees(Double(petal) * 72))
                        }
                        Circle().fill(Color(hex: 0xD06A09)).frame(width: 2.3, height: 2.3)
                    }
                        .frame(width: 8, height: 8)
                        .position(x: (swag + fraction) * step, y: 5 + 12 * (1 - (2 * fraction - 1) * (2 * fraction - 1)))
                }
                ForEach(0...count, id: \.self) { index in
                    ZStack {
                        Ellipse().fill(SankrantiStyle.green).frame(width: 8, height: 20).rotationEffect(.degrees(-30)).offset(x: -5, y: 13)
                        Ellipse().fill(Color(hex: 0x54A437)).frame(width: 8, height: 20).rotationEffect(.degrees(30)).offset(x: 5, y: 13)
                        Circle().fill(Color(hex: 0xE8830B)).frame(width: 10, height: 10)
                    }.position(x: CGFloat(index) * step, y: 5)
                }
            }
        }
        .frame(height: 29)
        .accessibilityHidden(true)
    }
}

struct SankrantiKite: View {
    var size: CGFloat = 34
    var variant = 0

    private var palette: [Color] {
        switch variant % 4 {
        case 1: return [Color(hex: 0x1865C1), SankrantiStyle.gold, Color(hex: 0xFFF9E8), Color(hex: 0x1865C1)]
        case 2: return [Color(hex: 0x7020B5), Color(hex: 0xF6BD25), Color(hex: 0xFFF9E8), Color(hex: 0x7020B5)]
        case 3: return [Color(hex: 0x098C70), SankrantiStyle.gold, Color(hex: 0xFFF9E8), Color(hex: 0x098C70)]
        default: return [Color(hex: 0xDA4338), Color(hex: 0xF6BD25), Color(hex: 0xFFF9E8), Color(hex: 0xDA4338)]
        }
    }

    private func panel(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Path {
        Path { path in
            path.move(to: a)
            path.addLine(to: b)
            path.addLine(to: c)
            path.closeSubpath()
        }
    }

    var body: some View {
        let top = CGPoint(x: size * 0.5, y: size * 0.05)
        let right = CGPoint(x: size * 0.92, y: size * 0.51)
        let bottom = CGPoint(x: size * 0.5, y: size * 0.98)
        let left = CGPoint(x: size * 0.08, y: size * 0.51)
        let center = CGPoint(x: size * 0.5, y: size * 0.51)
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: bottom)
                path.addCurve(to: CGPoint(x: size * 0.7, y: size * 1.42), control1: CGPoint(x: size * 0.88, y: size * 1.1), control2: CGPoint(x: size * 0.2, y: size * 1.2))
                path.addQuadCurve(to: CGPoint(x: size * 0.45, y: size * 1.65), control: CGPoint(x: size * 0.25, y: size * 1.51))
            }.stroke(Color(hex: 0x7B348B), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            panel(top, left, center).fill(palette[0])
            panel(top, center, right).fill(palette[1])
            panel(left, bottom, center).fill(palette[2])
            panel(center, bottom, right).fill(palette[3])
            Path { path in
                path.move(to: top); path.addLine(to: right); path.addLine(to: bottom)
                path.addLine(to: left); path.closeSubpath()
            }.stroke(Color.white, lineWidth: 1.2)
            Path { path in
                path.move(to: top); path.addLine(to: bottom)
                path.move(to: left); path.addLine(to: right)
            }.stroke(Color(hex: 0x7B348B).opacity(0.7), lineWidth: 0.7)
            Circle().fill(Color(hex: 0x7B348B)).frame(width: max(2.5, size * 0.1), height: max(2.5, size * 0.1))
                .position(center)
        }.frame(width: size, height: size * 1.7).accessibilityHidden(true)
    }
}

struct SankrantiFloatingKite: View {
    var size: CGFloat = 20
    var variant = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        SankrantiKite(size: size, variant: variant)
            .offset(y: floating ? -5 : 2)
            .rotationEffect(.degrees(floating ? 5 : -4))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { floating = true }
            }
            .onDisappear { floating = false }
            .accessibilityHidden(true)
    }
}

private struct SankrantiBannerKite: View {
    var size: CGFloat
    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.48))
                path.addQuadCurve(to: CGPoint(x: size * 0.62, y: size * 1.25), control: CGPoint(x: size * 0.95, y: size * 0.85))
                path.addQuadCurve(to: CGPoint(x: size * 0.85, y: size * 1.6), control: CGPoint(x: size * 0.3, y: size * 1.38))
            }.stroke(SankrantiStyle.gold, style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            RoundedRectangle(cornerRadius: 1).fill(Color(hex: 0xD32971))
                .frame(width: size * 0.55, height: size * 0.55).rotationEffect(.degrees(45))
                .overlay { Rectangle().fill(SankrantiStyle.gold).frame(width: 1, height: size * 0.65).rotationEffect(.degrees(45)) }
                .position(x: size * 0.5, y: size * 0.3)
        }.frame(width: size, height: size * 1.6).accessibilityHidden(true)
    }
}

struct SankrantiRangoli: View {
    var size: CGFloat = 42
    var body: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { index in
                Ellipse().fill(index.isMultiple(of: 2) ? Color(hex: 0xD32971) : SankrantiStyle.gold)
                    .frame(width: size * 0.18, height: size * 0.48)
                    .offset(y: -size * 0.24).rotationEffect(.degrees(Double(index) * 30))
            }
            ForEach(0..<8, id: \.self) { index in
                Ellipse().fill(index.isMultiple(of: 2) ? SankrantiStyle.green : Color(hex: 0x2879BD))
                    .frame(width: size * 0.13, height: size * 0.27)
                    .offset(y: -size * 0.13).rotationEffect(.degrees(Double(index) * 45))
            }
            Circle().fill(SankrantiStyle.gold).frame(width: size * 0.26, height: size * 0.26)
            Circle().fill(SankrantiStyle.cream).frame(width: size * 0.1, height: size * 0.1)
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}

struct SankrantiPot: View {
    var body: some View {
        ZStack {
            Capsule().fill(SankrantiStyle.green).frame(width: 5, height: 54).rotationEffect(.degrees(-15)).offset(x: 16, y: -15)
            Capsule().fill(Color(hex: 0x66A43A)).frame(width: 5, height: 58).rotationEffect(.degrees(12)).offset(x: 24, y: -17)
            Ellipse().fill(SankrantiStyle.maroon).frame(width: 43, height: 37).offset(x: -3, y: 13)
            Ellipse().fill(SankrantiStyle.gold).frame(width: 43, height: 7).offset(x: -3, y: 7)
            Ellipse().fill(.white).frame(width: 36, height: 13).offset(x: -3, y: 1)
            Ellipse().stroke(SankrantiStyle.gold, lineWidth: 2).frame(width: 31, height: 8).offset(x: -3, y: 22)
        }.frame(width: 57, height: 72).accessibilityHidden(true)
    }
}

struct SankrantiDivider: View {
    var body: some View {
        HStack(spacing: 0) {
            harvestLine
            SankrantiRangoli(size: 38).padding(.horizontal, 7)
            harvestLine.scaleEffect(x: -1)
        }.frame(height: 40).accessibilityHidden(true)
    }

    private var harvestLine: some View {
        GeometryReader { geometry in
            Path { path in
                let y = geometry.size.height / 2
                path.move(to: CGPoint(x: 2, y: y + 5))
                path.addQuadCurve(to: CGPoint(x: geometry.size.width, y: y), control: CGPoint(x: geometry.size.width * 0.45, y: y - 7))
                for index in 0..<5 {
                    let x = CGFloat(index) * 8 + 7
                    path.move(to: CGPoint(x: x, y: y + 3))
                    path.addQuadCurve(to: CGPoint(x: x + 7, y: y - 7), control: CGPoint(x: x + 1, y: y - 5))
                }
            }.stroke(SankrantiStyle.gold, style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
        }
    }
}

struct SankrantiCorner: View {
    var color = SankrantiStyle.gold
    var body: some View {
        Path { path in
            path.move(to: CGPoint(x: 3, y: 43))
            path.addQuadCurve(to: CGPoint(x: 43, y: 3), control: CGPoint(x: 5, y: 5))
            path.move(to: CGPoint(x: 3, y: 27))
            path.addQuadCurve(to: CGPoint(x: 27, y: 3), control: CGPoint(x: 4, y: 4))
            path.move(to: CGPoint(x: 3, y: 12))
            path.addQuadCurve(to: CGPoint(x: 12, y: 3), control: CGPoint(x: 3, y: 3))
            path.move(to: CGPoint(x: 10, y: 35))
            path.addQuadCurve(to: CGPoint(x: 35, y: 10), control: CGPoint(x: 11, y: 11))
        }
        .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        .frame(width: 46, height: 46)
        .accessibilityHidden(true)
    }
}

struct SankrantiPageHeading: View {
    let title: String
    var body: some View {
        HStack(alignment: .center, spacing: 7) {
            Text(title).font(Cars365Style.font(20, .bold)).foregroundStyle(SankrantiStyle.maroon)
            SankrantiFloatingKite(size: 17, variant: 1).frame(width: 22, height: 27)
            Spacer(minLength: 0)
        }
    }
}

struct SankrantiScreenHeader: View {
    let title: String
    var onBack: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SankrantiGarland()
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [SankrantiStyle.cream, Color(hex: 0xFFE7B2)], startPoint: .top, endPoint: .bottom)
                HStack(alignment: .center, spacing: 3) {
                    Button { if let onBack { onBack() } else { dismiss() } } label: {
                        MaterialIcon(name: "arrow_back", size: 23).frame(width: 44, height: 44)
                    }.accessibilityLabel("Navigate back")
                    Text(title).font(Cars365Style.font(17, .bold)).lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 0)
                    SankrantiFloatingKite(size: 21).frame(width: 24, height: 44)
                    Text("Happy\nSankranti").font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundStyle(SankrantiStyle.maroon).multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.75).frame(width: 108)
                    SankrantiPot().scaleEffect(0.58).frame(width: 30, height: 55)
                }
                .foregroundStyle(SankrantiStyle.green)
                .padding(.horizontal, 9).padding(.bottom, 12)
                Capsule().fill(SankrantiStyle.gold).frame(height: 4)
            }.frame(height: 91)
        }
        .background(SankrantiStyle.cream)
    }
}

struct FestivalUtilityCard: View {
    let title: String
    let subtitle: String
    let fill: Color
    let icon: String
    var artwork: String? = nil
    var accent = SankrantiStyle.maroon

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 17).fill(fill)
            SankrantiCorner().rotationEffect(.degrees(180))
                .frame(width: 46, height: 46).opacity(0.8)
            VStack(alignment: .leading, spacing: 4) {
                Spacer(minLength: 0)
                Text(title).font(Cars365Style.font(16, .bold)).foregroundStyle(accent)
                    .lineLimit(1).minimumScaleFactor(0.82)
                Text(subtitle).font(Cars365Style.font(11)).foregroundStyle(Cars365Style.ink)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.leading, 14).padding(.trailing, 8).padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                Spacer()
                if let artwork {
                    Image(artwork).resizable().scaledToFit().frame(width: 60, height: 44)
                } else {
                    MaterialIcon(name: icon, size: 33).foregroundStyle(accent)
                        .frame(width: 56, height: 44)
                }
            }.padding(.top, 4).padding(.trailing, 10)
        }
        .frame(height: 90)
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(SankrantiStyle.gold.opacity(0.35), lineWidth: 0.8))
        .contentShape(RoundedRectangle(cornerRadius: 17))
    }
}

struct FestivalPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct SankrantiHero: View {
    let title: String
    let subtitle: String
    var carArt = "home_buy_cars"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    var body: some View {
        GeometryReader { geometry in
        ZStack(alignment: .leading) {
            LinearGradient(colors: [SankrantiStyle.cream, SankrantiStyle.paleGold], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color.white.opacity(0.5)).frame(width: 130, height: 130)
                .position(x: geometry.size.width - 28, y: 12)
            SankrantiBannerKite(size: 24).position(x: geometry.size.width * 0.53, y: appeared ? 45 : 53)
                .opacity(appeared || reduceMotion ? 1 : 0)
            HStack(alignment: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Happy Sankranti").font(.system(size: 18, weight: .bold, design: .serif)).foregroundStyle(SankrantiStyle.maroon)
                    Text(title).font(Cars365Style.font(19, .black)).foregroundStyle(SankrantiStyle.green).fixedSize(horizontal: false, vertical: true)
                    Text(subtitle).font(Cars365Style.font(11, .medium)).foregroundStyle(SankrantiStyle.maroon).fixedSize(horizontal: false, vertical: true)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 16).padding(.bottom, 30)
                Image(carArt).resizable().scaledToFit()
                    .frame(width: geometry.size.width * 0.44, height: 120, alignment: .bottom)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            SankrantiPot().position(x: geometry.size.width * 0.58, y: 116)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SankrantiStyle.gold.opacity(0.7), lineWidth: 1))
        .accessibilityElement(children: .combine)
        }
        .frame(height: 152)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.45)) { appeared = true }
        }
    }
}

struct SankrantiAuctionBanner: View {
    let width: CGFloat
    var showsAction = true

    var body: some View {
        let scale = min(1, width / 361)
        let height = width / 3.08

        ZStack(alignment: .topLeading) {
            Image("home_banner_auction_sankranti")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2 * scale) {
                HStack(alignment: .center, spacing: 5 * scale) {
                    SankrantiBrandLogo(height: 30 * scale)
                    Text("Happy\nSankranti")
                        .font(.system(size: 10 * scale, weight: .bold, design: .serif))
                        .foregroundStyle(SankrantiStyle.maroon)
                        .lineLimit(2)
                }
                Text("AUCTION CARS")
                    .font(Cars365Style.font(18 * scale, .black))
                    .foregroundStyle(SankrantiStyle.green)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text("Better cars. Better bids.")
                    .font(Cars365Style.font(9 * scale, .semibold))
                    .foregroundStyle(SankrantiStyle.maroon)
                    .lineLimit(1)
                if showsAction {
                    HStack(spacing: 4 * scale) {
                        Text("VIEW AUCTIONS")
                        Image(systemName: "arrow.right")
                    }
                    .font(Cars365Style.font(9 * scale, .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9 * scale)
                    .frame(height: 20 * scale)
                    .background(SankrantiStyle.green, in: Capsule())
                    .padding(.top, 3 * scale)
                }
            }
            .padding(.leading, 13 * scale)
            .padding(.top, 14 * scale)

            if showsAction {
                HStack(spacing: 4 * scale) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index == 0 ? SankrantiStyle.green : Color.white.opacity(0.9))
                            .frame(width: 5 * scale, height: 5 * scale)
                    }
                }
                .position(x: width * 0.5, y: height - 8 * scale)
                .accessibilityHidden(true)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SankrantiStyle.gold.opacity(0.65), lineWidth: 0.8))
        .accessibilityElement(children: .combine)
    }
}
