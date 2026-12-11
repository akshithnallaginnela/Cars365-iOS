import SwiftUI

struct RequestStatusRow: View {
    let request: RequestStatus

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(request.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                Text("Reference: \(request.id)")
                    .font(.caption2)
                    .foregroundStyle(Cars365Style.secondary)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
            Text(request.status.capitalized)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Cars365Style.green)
        }
        .padding(.vertical, 4)
    }
}
