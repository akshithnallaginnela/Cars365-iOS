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

            ZStack {
                SankrantiStyle.cream

                LinearGradient(
                    colors: [SankrantiStyle.cream, Color(hex: 0xFFF0D2)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .opacity(festivalVisible ? 1 : 0)

                Circle()
                    .fill(SankrantiStyle.gold.opacity(0.13))
                    .frame(width: min(width * 0.79, 340), height: min(width * 0.79, 340))
                    .position(x: width / 2, y: height / 2 - 8)
                    .opacity(festivalVisible ? 1 : 0)

                SankrantiGarland()
                    .padding(.top, max(geometry.safeAreaInsets.top, 48))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .opacity(festivalVisible ? 1 : 0)

                kite(size: 27, variant: 0, x: width * 0.18, y: height * 0.29, tilt: -7)
                kite(size: 22, variant: 1, x: width * 0.83, y: height * 0.25, tilt: 8)

                SankrantiBrandLogo(height: min(100, (width - 32) / 2))
                    .scaleEffect(logoSettled ? 1 : 0.98)
                    .offset(y: logoSettled ? 0 : 2)
                    .position(x: width / 2, y: height / 2)

                Text("Happy Sankranti")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundStyle(SankrantiStyle.maroon)
                    .minimumScaleFactor(0.8)
                    .position(x: width / 2, y: height / 2 + 122)
                    .opacity(messageVisible ? 1 : 0)
                    .offset(y: messageVisible ? 0 : 8)

                HStack(spacing: 9) {
                    Capsule().fill(SankrantiStyle.gold.opacity(0.72)).frame(width: 54, height: 1.5)
                    SankrantiRangoli(size: 40)
                    Capsule().fill(SankrantiStyle.gold.opacity(0.72)).frame(width: 54, height: 1.5)
                }
                .position(x: width / 2, y: height - max(geometry.safeAreaInsets.bottom, 28) - 66)
                .opacity(festivalVisible ? 1 : 0)
            }
            .frame(width: width, height: height)
            .onAppear {
                guard !logoSettled else { return }
                if reduceMotion {
                    logoSettled = true
                    festivalVisible = true
                    messageVisible = true
                } else {
                    withAnimation(.easeOut(duration: 0.55)) { logoSettled = true }
                    withAnimation(.easeOut(duration: 0.75).delay(0.18)) { festivalVisible = true }
                    withAnimation(.easeOut(duration: 0.65).delay(0.36)) { messageVisible = true }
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
        SankrantiKite(size: size, variant: variant)
            .rotationEffect(.degrees(tilt + (floating ? 4 : -3)))
            .offset(y: floating ? -5 : 3)
            .position(x: x, y: y)
            .opacity(festivalVisible ? 1 : 0)
    }
}
