import SwiftUI

struct SankrantiSplashScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var logoSettled = false
    @State private var festivalVisible = false
    @State private var messageVisible = false
    @State private var floating = false

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let logoHeight = min(96, (width - 48) / 2)

            ZStack {
                SankrantiStyle.cream

                LinearGradient(
                    colors: [SankrantiStyle.cream, Color(hex: 0xFFF0D2)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .opacity(festivalVisible ? 1 : 0)

                SankrantiGarland()
                    .padding(.top, max(geometry.safeAreaInsets.top, 48))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .opacity(festivalVisible ? 1 : 0)

                kite(size: 26, variant: 0, x: width * 0.17, y: height * 0.28, tilt: -7)
                kite(size: 19, variant: 2, x: width * 0.43, y: height * 0.20, tilt: 9)
                kite(size: 23, variant: 1, x: width * 0.81, y: height * 0.25, tilt: 7)
                kite(size: 17, variant: 3, x: width * 0.10, y: height * 0.43, tilt: -10)
                kite(size: 18, variant: 2, x: width * 0.88, y: height * 0.40, tilt: 11)

                VStack(spacing: 0) {
                    SankrantiBrandLogo(height: logoHeight)
                        // The kite is part of the asset; center the wordmark visually.
                        .offset(x: 9)
                        .padding(.bottom, 22)

                    VStack(spacing: 0) {
                        Text("Happy")
                            .font(.system(size: 19, weight: .semibold, design: .serif))
                        Text("Sankranti")
                            .font(.system(size: 35, weight: .bold, design: .serif))
                            .italic()
                    }
                    .foregroundStyle(SankrantiStyle.maroon)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Happy Sankranti")
                    .accessibilityIdentifier("splash.greeting")
                    .opacity(messageVisible ? 1 : 0)
                    .offset(y: messageVisible ? 0 : 8)

                    HStack(spacing: 10) {
                        Capsule().fill(SankrantiStyle.gold).frame(width: 35, height: 1.5)
                        Diamond().fill(SankrantiStyle.gold).frame(width: 7, height: 7)
                        Capsule().fill(SankrantiStyle.gold).frame(width: 35, height: 1.5)
                    }
                    .padding(.top, 10)
                    .opacity(messageVisible ? 1 : 0)

                    SankrantiMuggu(size: min(98, width * 0.26))
                        .padding(.top, 23)
                        .opacity(messageVisible ? 1 : 0)
                        .scaleEffect(messageVisible ? 1 : 0.92)
                }
                .frame(width: width - 32)
                .position(x: width / 2, y: height * 0.53)
                .offset(y: logoSettled ? 0 : min(90, height * 0.10))
            }
            .frame(width: width, height: height)
            .onAppear {
                guard !logoSettled else { return }
                if reduceMotion {
                    logoSettled = true
                    festivalVisible = true
                    messageVisible = true
                } else {
                    withAnimation(.easeInOut(duration: 0.75)) { logoSettled = true }
                    withAnimation(.easeOut(duration: 0.7).delay(0.14)) { festivalVisible = true }
                    withAnimation(.easeOut(duration: 0.6).delay(0.42)) { messageVisible = true }
                    withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) { floating = true }
                }
            }
            .onDisappear { floating = false }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("festival.splash")
    }

    private func kite(size: CGFloat, variant: Int, x: CGFloat, y: CGFloat, tilt: Double) -> some View {
        let leading = variant.isMultiple(of: 2)
        return SankrantiKite(size: size, variant: variant)
            .rotationEffect(.degrees(tilt + (floating ? (leading ? 4 : -3) : (leading ? -3 : 4))))
            .offset(y: floating ? (leading ? -5 : 2) : (leading ? 2 : -5))
            .position(x: x, y: y)
            .opacity(festivalVisible ? 1 : 0)
    }
}

private struct SankrantiMuggu: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { index in
                Ellipse()
                    .stroke(SankrantiStyle.green.opacity(0.8), lineWidth: 1.5)
                    .frame(width: size * 0.23, height: size * 0.43)
                    .offset(y: -size * 0.22)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
            RoundedRectangle(cornerRadius: 2)
                .stroke(SankrantiStyle.gold, lineWidth: 2)
                .frame(width: size * 0.34, height: size * 0.34)
                .rotationEffect(.degrees(45))
            ForEach(0..<8, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 2) ? SankrantiStyle.maroon : SankrantiStyle.gold)
                    .frame(width: 4, height: 4)
                    .offset(y: -size * 0.43)
                    .rotationEffect(.degrees(Double(index) * 45))
            }
            Circle().fill(SankrantiStyle.maroon).frame(width: 7, height: 7)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        }
    }
}
