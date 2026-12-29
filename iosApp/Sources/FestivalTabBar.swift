import SwiftUI

struct FestivalTabBar: View {
    @Binding var selection: AppTab
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var indicatorIndex: CGFloat = 0

    var body: some View {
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
            .shadow(color: SankrantiStyle.maroon.opacity(0.14), radius: 12, y: 4)
            .padding(.horizontal, 9)
            .padding(.top, 5)
            .padding(.bottom, 3)
            .onAppear { indicatorIndex = index(for: selection) }
            .onChange(of: selection) { selected in moveIndicator(to: selected) }
    }

    private var tabItems: some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 1
            let slotWidth = max(0, (geometry.size.width - spacing * 4) / 5)
            ZStack(alignment: .leading) {
                selectedPill(width: slotWidth)
                    .offset(x: indicatorIndex * (slotWidth + spacing))
                    .allowsHitTesting(false)

                HStack(spacing: spacing) {
                    ForEach(AppTab.allCases, id: \.self) { item in
                        let selected = selection == item
                        Button {
                            moveIndicator(to: item)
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

    private func selectedPill(width: CGFloat) -> some View {
        Capsule()
            .fill(Color(hex: 0xDFF0C8))
            .frame(width: width, height: 62)
    }

    private func index(for item: AppTab) -> CGFloat {
        CGFloat(AppTab.allCases.firstIndex(of: item) ?? 0)
    }

    private func moveIndicator(to item: AppTab) {
        let target = index(for: item)
        guard indicatorIndex != target else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.42)) {
            indicatorIndex = target
        }
    }
}
