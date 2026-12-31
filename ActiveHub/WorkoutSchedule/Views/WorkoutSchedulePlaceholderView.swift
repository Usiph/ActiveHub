import Combine
import SwiftUI

/// Temporary screen for the parts built in the second half
/// (workout logger, session details, history).
struct WorkoutSchedulePlaceholderView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            WSBackHeader(title: title)
            Spacer()
            VStack(spacing: 10) {
                Image(systemName: "hammer")
                    .font(.largeTitle)
                    .foregroundStyle(WSTheme.brandPrimary)
                Text(message)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(WSTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            Spacer()
        }
        .padding(20)
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()   // shared helper in Shared/Navigation
    }
}
