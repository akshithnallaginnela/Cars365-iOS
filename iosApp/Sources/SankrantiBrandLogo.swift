import SwiftUI

/// Keeps the CARS 365 mark intact while carrying one small kite and a sunrise
/// through the same logo footprint. The decoration stays legible at toolbar size.
struct SankrantiBrandLogo: View {
    var height: CGFloat = 42
    var decorationsVisible = true

    private var width: CGFloat { height * (height >= 60 ? 2.8 : 2.6) }

    var body: some View {
        ZStack {
            Image("cars365_launch_logo")
                .resizable()
                .scaledToFill()
                .frame(width: height * 2.3, height: height)
                .clipped()
                .blendMode(.multiply)

            Circle()
                .fill(SankrantiStyle.gold.opacity(0.22))
                .frame(width: height * 0.42, height: height * 0.42)
                .position(x: width * 0.88, y: height * 0.22)
                .opacity(decorationsVisible ? 1 : 0)

            Path { path in
                path.move(to: CGPoint(x: width * 0.76, y: height * 0.76))
                path.addQuadCurve(
                    to: CGPoint(x: width * 0.88, y: height * 0.34),
                    control: CGPoint(x: width * 0.98, y: height * 0.66)
                )
            }
            .stroke(SankrantiStyle.gold, style: StrokeStyle(lineWidth: max(0.8, height * 0.012), lineCap: .round))
            .opacity(decorationsVisible ? 1 : 0)

            SankrantiKite(size: height * 0.29)
                .rotationEffect(.degrees(8))
                .position(x: width * 0.88, y: height * 0.23)
                .opacity(decorationsVisible ? 1 : 0)

            if height >= 60 {
                SankrantiRangoli(size: height * 0.2)
                    .position(x: width * 0.89, y: height * 0.84)
                    .opacity(decorationsVisible ? 1 : 0)
            }
        }
        .frame(width: width, height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("CARS 365 Sankranti logo")
    }
}
