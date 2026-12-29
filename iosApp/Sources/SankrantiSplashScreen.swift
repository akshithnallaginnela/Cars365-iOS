import SwiftUI

struct SankrantiSplashScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false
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
                .opacity(revealed ? 1 : 0)

                Circle()
                    .fill(SankrantiStyle.gold.opacity(0.13))
                    .frame(width: min(width * 0.79, 340), height: min(width * 0.79, 340))
                    .position(x: width / 2, y: height / 2 - 8)
                    .opacity(revealed ? 1 : 0)

                SankrantiGarland()
                    .padding(.top, max(geometry.safeAreaInsets.top, 48))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .opacity(revealed ? 1 : 0)

                kite(size: 27, variant: 0, x: width * 0.18, y: height * 0.29, tilt: -7)
                kite(size: 22, variant: 1, x: width * 0.83, y: height * 0.25, tilt: 8)

                SankrantiBrandLogo(height: 100, decorationsVisible: revealed)
                    .frame(width: 280, height: 150)
                    .background(.white, in: RoundedRectangle(cornerRadius: revealed ? 22 : 0))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(SankrantiStyle.gold.opacity(revealed ? 0.48 : 0), lineWidth: 1)
                    }
                    .shadow(color: SankrantiStyle.maroon.opacity(revealed ? 0.08 : 0), radius: 16, y: 7)
                    .position(x: width / 2, y: height / 2)

                Text("Happy Sankranti")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundStyle(SankrantiStyle.maroon)
                    .minimumScaleFactor(0.8)
                    .position(x: width / 2, y: height / 2 + 122)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 10)

                HStack(spacing: 9) {
                    Capsule().fill(SankrantiStyle.gold.opacity(0.72)).frame(width: 54, height: 1.5)
                    SankrantiRangoli(size: 40)
                    Capsule().fill(SankrantiStyle.gold.opacity(0.72)).frame(width: 54, height: 1.5)
                }
                .position(x: width / 2, y: height - max(geometry.safeAreaInsets.bottom, 28) - 66)
                .opacity(revealed ? 1 : 0)
            }
            .frame(width: width, height: height)
            .onAppear {
                guard !revealed else { return }
                if reduceMotion {
                    revealed = true
                } else {
                    withAnimation(.easeOut(duration: 0.9).delay(0.12)) { revealed = true }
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
            .opacity(revealed ? 1 : 0)
    }
}
