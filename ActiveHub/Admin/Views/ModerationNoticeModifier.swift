import FirebaseAuth
import SwiftUI

extension View {
    /// Added to the member and coach tab bars in RootView. When the app opens it records
    /// the person as active today, and shows any warning the admin sent.
    func moderationNotices() -> some View {
        modifier(ModerationNoticeModifier())
    }
}

private struct ModerationNoticeModifier: ViewModifier {
    @Environment(AuthViewModel.self) private var auth
    @State private var warning: PendingWarning?

    func body(content: Content) -> some View {
        content
            .task(id: auth.firebaseUser?.uid) {
                guard let uid = auth.firebaseUser?.uid else { return }
                await MemberModerationService.recordActiveToday(userID: uid)
                warning = await MemberModerationService.pendingWarning(userID: uid)
            }
            .alert("A message from the ActiveHub team",
                   isPresented: Binding(get: { warning != nil },
                                        set: { if !$0 { markAsRead() } })) {
                Button("I understand") { markAsRead() }
            } message: {
                Text(warningText)
            }
    }

    private var warningText: String {
        guard let warning else { return "" }
        return "\(warning.message)\n\nSent \(AdminFormat.day(warning.createdAt)). Repeated problems can lead to a suspension."
    }

    private func markAsRead() {
        guard warning != nil, let uid = auth.firebaseUser?.uid else { return }
        warning = nil
        Task { await MemberModerationService.clearPendingWarning(userID: uid) }
    }
}
