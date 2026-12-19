import SwiftUI
import UIKit

struct FullCarGallery: View {
    let selection: GallerySelection
    @State private var page: Int
    @Environment(\.dismiss) private var dismiss
    init(selection: GallerySelection) { self.selection = selection; _page = State(initialValue: selection.initialIndex) }
    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            TabView(selection: $page) {
                ForEach(Array(selection.urls.enumerated()), id: \.offset) { index, url in
                    FullCarPhoto(url: url).tag(index)
                }
            }.tabViewStyle(.page(indexDisplayMode: .never))
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 20, weight: .semibold)).frame(width: 48, height: 48) }.accessibilityLabel("Close photo")
                Spacer()
                Text("\(page + 1) / \(selection.urls.count)").font(Cars365Style.font(14, .semibold))
            }.foregroundStyle(.white).padding(.horizontal, 12).background(Color.black.opacity(0.6))
        }.preferredColorScheme(.dark)
    }
}

private struct FullCarPhoto: View {
    let url: URL
    @State private var image: UIImage?
    @State private var errorMessage: String?
    @State private var attempt = 0
    var body: some View {
        Group {
            if let image { ZoomableCarImage(image: image) }
            else if let errorMessage {
                VStack(spacing: 16) { Text(errorMessage); Button("Try again") { attempt += 1 } }.foregroundStyle(.white).padding(24)
            } else { ProgressView().tint(.white) }
        }.task(id: attempt) {
            errorMessage = nil
            do {
                var request = URLRequest(url: url); request.timeoutInterval = 25
                let (data, response) = try await Cars365URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), data.count <= 30 * 1024 * 1024, let loaded = UIImage(data: data) else { throw URLError(.cannotDecodeContentData) }
                guard !Task.isCancelled else { return }
                image = loaded
            } catch { if !Task.isCancelled { errorMessage = "This photo could not be loaded. Check your connection and try again." } }
        }
    }
}

private struct ZoomableCarImage: UIViewRepresentable {
    let image: UIImage
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.delegate = context.coordinator; scroll.minimumZoomScale = 1; scroll.maximumZoomScale = 5
        scroll.backgroundColor = .black; scroll.showsHorizontalScrollIndicator = false; scroll.showsVerticalScrollIndicator = false
        let photo = UIImageView(image: image)
        photo.contentMode = .scaleAspectFit; photo.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(photo)
        NSLayoutConstraint.activate([
            photo.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            photo.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            photo.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            photo.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            photo.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            photo.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        context.coordinator.photo = photo
        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.doubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2; scroll.addGestureRecognizer(doubleTap)
        scroll.isAccessibilityElement = true; scroll.accessibilityLabel = "Car photo. Pinch or double tap to zoom."
        return scroll
    }
    func updateUIView(_ scroll: UIScrollView, context: Context) {
        if context.coordinator.photo?.image !== image { context.coordinator.photo?.image = image; scroll.setZoomScale(1, animated: false) }
    }
    final class Coordinator: NSObject, UIScrollViewDelegate {
        weak var photo: UIImageView?
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }
        @objc func doubleTap(_ gesture: UITapGestureRecognizer) {
            guard let scroll = gesture.view as? UIScrollView else { return }
            scroll.setZoomScale(scroll.zoomScale > 1 ? 1 : 2.5, animated: !UIAccessibility.isReduceMotionEnabled)
        }
    }
}
