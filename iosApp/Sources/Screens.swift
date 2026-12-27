import Foundation
import SwiftUI
import AVKit

struct CarPhoto: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let url: URL?
    var contentMode: ContentMode = .fill

    var body: some View {
        Group {
            if let url {
                remotePhoto(url)
                    .id(url)
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private func remotePhoto(_ url: URL) -> some View {
        AsyncImage(url: url, transaction: Transaction(animation: reduceMotion ? nil : .easeOut(duration: 0.2))) { phase in
            switch phase {
            case .success(let image): image.resizable().aspectRatio(contentMode: contentMode)
            case .failure: placeholder
            case .empty: placeholder.overlay { ProgressView() }
            @unknown default: placeholder
            }
        }
    }

    private var placeholder: some View {
        Rectangle().fill(Color.gray.opacity(0.1))
            .overlay(MaterialIcon(name: "directions_car", size: 28).foregroundStyle(Cars365Style.secondary))
    }
}

struct ErrorNotice: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(message).font(Cars365Style.font(12)).foregroundStyle(Cars365Style.ink)
            Spacer()
            Button("Retry", action: retry).font(Cars365Style.font(12, .bold))
        }
        .padding(14)
        .background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Cars365Style.border))
    }
}

struct EmptyState: View {
    let title: String
    let symbol: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Cars365Style.green)
            Text(title).font(.headline).foregroundStyle(Cars365Style.ink)
            Text(message).font(.subheadline).foregroundStyle(Cars365Style.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 190)
        .padding(20)
    }
}
