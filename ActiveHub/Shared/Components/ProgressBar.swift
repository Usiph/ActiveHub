import SwiftUI

// A progress bar: orange running into amber, on a soft orange track.
// A bar with any progress is always at least as wide as it is tall, so it never shows as a dot.
struct ProgressBar: View {
    var value: Double
    var height: CGFloat = 8

    private var progress: Double { min(max(value, 0), 1) }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.brandTint)
                if progress > 0 {
                    Capsule()
                        .fill(Theme.brandGradientHorizontal)
                        .frame(width: max(geo.size.height, geo.size.width * progress))
                }
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.4), value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityValue(Text("\(Int((progress * 100).rounded())) percent"))
    }
}

#Preview("Light") {
    VStack(spacing: 16) {
        ProgressBar(value: 0)
        ProgressBar(value: 0.02)
        ProgressBar(value: 0.6)
        ProgressBar(value: 1, height: 12)
    }
    .padding()
    .background(Theme.bgCard)
}

#Preview("Dark") {
    VStack(spacing: 16) {
        ProgressBar(value: 0)
        ProgressBar(value: 0.02)
        ProgressBar(value: 0.6)
        ProgressBar(value: 1, height: 12)
    }
    .padding()
    .background(Theme.bgCard)
    .preferredColorScheme(.dark)
}
