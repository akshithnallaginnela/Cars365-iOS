import SwiftUI

/// A transparent version of the CARS 365 mark with an integrated Sankranti kite.
struct SankrantiBrandLogo: View {
    var height: CGFloat = 42

    var body: some View {
        Image("cars365_sankranti_logo")
            .resizable()
            .scaledToFit()
            .frame(width: height * 2, height: height)
            .accessibilityLabel("CARS 365 Sankranti logo")
    }
}
