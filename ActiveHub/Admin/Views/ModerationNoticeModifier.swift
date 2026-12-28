import FirebaseAuth
import SwiftUI

extension View {
    /// Added to the member and coach tab bars in RootView. When the app opens it records
    /// the person as active today, and shows what the admin left for them: a removed
    /// post or comment, and any warning.
    func moderationNotices() -> some View {
        modifier(ModerationNoticeModifier())
    }
}

private struct ModerationNoticeModifier: ViewModifier {
    @Environment(AuthViewModel.self) private var auth
    @State private var notices: [ModerationNotice] = []

    func body(content: Content) -> some View {
        content
            .task(id: auth.firebaseUser?.uid) {
                guard let uid = auth.firebaseUser?.uid else { return }
                await MemberModerationService.recordActiveToday(userID: uid)
                notices = await MemberModerationService.pendingNotices(userID: uid)
            }
            .alert(title,
                   isPresented: Binding(get: { !notices.isEmpty },
                                        set: { if !$0 { markAsRead() } })) {
                Button("I understand") { markAsRead() }
            } message: {
                Text(message)
            }
    }

    /// One notice uses its own title; a removal plus a warning get one shared title.
    private var title: String {
        notices.count == 1 ? (notices.first?.title ?? "") : "Messages from the ActiveHub team"
    }

    private var message: String {
        notices.count == 1
            ? (notices.first?.message ?? "")
            : notices.map { "\($0.title)\n\($0.message)" }.joined(separator: "\n\n")
    }

    private func markAsRead() {
        guard !notices.isEmpty, let uid = auth.firebaseUser?.uid else { return }
        notices = []
        Task { await MemberModerationService.clearNotices(userID: uid) }
    }
}
