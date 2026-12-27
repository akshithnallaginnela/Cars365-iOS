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
                    Circle().fill(index.isMultiple(of: 3) ? Color(hex: 0xF27D0C) : SankrantiStyle.gold)
                        .frame(width: 7, height: 7)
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
            ForEach(0..<8, id: \.self) { index in
                Ellipse().fill(index.isMultiple(of: 2) ? Color(hex: 0xD32971) : SankrantiStyle.gold)
                    .frame(width: size * 0.23, height: size * 0.52)
                    .offset(y: -size * 0.22).rotationEffect(.degrees(Double(index) * 45))
            }
            Circle().fill(SankrantiStyle.green).frame(width: size * 0.25, height: size * 0.25)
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
            Rectangle().fill(SankrantiStyle.gold).frame(height: 1)
            SankrantiRangoli(size: 36).padding(.horizontal, 8)
            Rectangle().fill(SankrantiStyle.gold).frame(height: 1)
        }.frame(height: 40).accessibilityHidden(true)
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
            SankrantiKite(size: 24).position(x: geometry.size.width * 0.53, y: appeared ? 45 : 53)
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
            SankrantiRangoli(size: 30).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading).padding(7)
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
