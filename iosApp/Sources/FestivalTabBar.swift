import SwiftUI

struct FestivalTabBar: View {
    @Binding var selection: AppTab
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if #available(iOS 26.0, *) {
                if reduceTransparency {
                    fallbackBar
                } else {
                    GlassEffectContainer(spacing: 4) {
                        tabItems
                            .padding(5)
                            .background(SankrantiStyle.cream.opacity(0.12), in: Capsule())
                            .glassEffect(.regular.tint(SankrantiStyle.cream.opacity(0.25)), in: Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(0.7), lineWidth: 1))
                            .overlay(Capsule().strokeBorder(SankrantiStyle.gold.opacity(0.28), lineWidth: 0.7).padding(1))
                    }
                }
            } else {
                fallbackBar
            }
        }
        .shadow(color: SankrantiStyle.maroon.opacity(0.14), radius: 12, y: 4)
        .padding(.horizontal, 9)
        .padding(.top, 5)
        .padding(.bottom, 3)
    }

    private var fallbackBar: some View {
        tabItems
            .padding(5)
            .background {
                if reduceTransparency {
                    Capsule().fill(SankrantiStyle.cream)
                } else {
                    Capsule().fill(.ultraThinMaterial)
                }
            }
            .overlay(Capsule().strokeBorder(SankrantiStyle.gold.opacity(0.45), lineWidth: 1))
    }

    private var tabItems: some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 1
            let slotWidth = max(0, (geometry.size.width - spacing * 4) / 5)
            let selectedIndex = AppTab.allCases.firstIndex(of: selection) ?? 0

            ZStack(alignment: .leading) {
                selectedPill(width: slotWidth)
                    .offset(x: CGFloat(selectedIndex) * (slotWidth + spacing))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: selection)
                    .allowsHitTesting(false)

                HStack(spacing: spacing) {
                    ForEach(AppTab.allCases, id: \.self) { item in
                        let selected = selection == item
                        Button {
                            selection = item
                        } label: {
                            VStack(spacing: 2) {
                                MaterialIcon(name: item.icon, size: 24)
                                Text(item.label)
                                    .font(Cars365Style.font(11, selected ? .bold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .foregroundStyle(selected ? SankrantiStyle.green : Color(hex: 0x3E4145))
                            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: selection)
                            .frame(width: slotWidth, height: 62)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(FestivalPressStyle())
                        .accessibilityIdentifier("tab.\(item.rawValue)")
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            .frame(width: geometry.size.width, height: 62)
        }
        .frame(height: 62)
    }

    @ViewBuilder
    private func selectedPill(width: CGFloat) -> some View {
        if #available(iOS 26.0, *), !reduceTransparency {
            Capsule()
                .fill(SankrantiStyle.green.opacity(0.08))
                .frame(width: width, height: 62)
                .glassEffect(.regular.tint(SankrantiStyle.green.opacity(0.22)), in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.52), lineWidth: 0.8))
        } else {
            Capsule()
                .fill(Color(hex: 0xDFF0C8))
                .frame(width: width, height: 62)
        }
    }
}
