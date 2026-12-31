import FirebaseAuth
import SwiftUI

/// Shown on Feature 1's Account suspended screen: why the account is suspended and until when,
/// and the member's appeal (send one, or see the admin's answer).
struct SuspensionDetailsCard: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.scenePhase) private var scenePhase
    @State private var reason: String?
    @State private var until: Date?
    @State private var appeal: SuspensionAppeal?
    @State private var hasLoaded = false
    @State private var showAppealForm = false
    @State private var isChecking = false

    var body: some View {
        VStack(spacing: 16) {
            detailsCard
            if hasLoaded {
                appealCard
            }
        }
        .task { await load() }
        // Opens the app the moment the suspension ends, while this screen is showing
        .task(id: until) { await waitForEnd() }
        // Coming back to the app after the end time (it may have been in the background)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await openAppIfEnded() } }
        }
        .sheet(isPresented: $showAppealForm) {
            AppealFormView { sent in
                appeal = sent
            }
        }
    }

    private var detailsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            AdminStatusTag(text: "ACCOUNT SUSPENDED", style: .danger)

            if hasLoaded {
                Text(until.map { "Suspended until \(AdminFormat.dayAndTime($0))" } ?? "Suspended with no end date")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Reason: \(reason ?? "Community guideline violations")")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                if let until, until > Date() {
                    // Counts down by itself
                    Text("Ends in \(Text(until, style: .relative)). ActiveHub opens by itself when the time is up.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                } else if until != nil {
                    Text("Your suspension has ended. Opening ActiveHub...")
                        .font(.caption)
                        .foregroundStyle(Theme.successText)
                }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private var appealCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch appeal?.status {
            case nil:
                Text("Think this is a mistake?")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("You can send one appeal for this suspension. The ActiveHub team will read it and decide whether to lift the suspension.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                Button("Appeal suspension") { showAppealForm = true }
                    .buttonStyle(.main)
                    .padding(.top, 4)

            case .pending?:
                AdminStatusTag(text: "APPEAL SENT", style: .warning)
                Text("Your appeal is being reviewed")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Sent \(AdminFormat.day(appeal?.createdAt ?? Date())). You'll see the answer here.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                checkButton(title: "Check for an answer")

            case .approved?:
                AdminStatusTag(text: "APPEAL APPROVED", style: .success)
                Text("Your suspension has been lifted")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                noteText
                checkButton(title: "Continue to ActiveHub")

            case .denied?:
                AdminStatusTag(text: "APPEAL DENIED", style: .danger)
                Text("The suspension stays")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                noteText
                Text("This decision is final for this suspension.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private var noteText: some View {
        if let note = appeal?.decisionNote, !note.isEmpty {
            Text("Note from the team: \(note)")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func checkButton(title: String) -> some View {
        Button {
            Task { await checkAgain() }
        } label: {
            if isChecking { ProgressView() } else { Text(title) }
        }
        .buttonStyle(.outline)
        .disabled(isChecking)
        .padding(.top, 4)
    }

    private func load() async {
        guard let uid = auth.firebaseUser?.uid else { return }
        let details = await MemberModerationService.suspensionDetails(userID: uid)
        reason = details.reason
        until = details.until
        appeal = await MemberModerationService.appealForCurrentSuspension(userID: uid)
        hasLoaded = true
    }

    /// Sleeps until the end time, then lets the member in. Restarts when `until` changes
    /// and stops when the screen goes away.
    private func waitForEnd() async {
        guard let until else { return }
        let seconds = until.timeIntervalSinceNow
        if seconds > 0 {
            try? await Task.sleep(for: .seconds(seconds + 1))
            guard !Task.isCancelled else { return }
        }
        await openAppIfEnded()
    }

    /// Feature 1's loadAppUser lifts an ended suspension and then shows the app.
    private func openAppIfEnded() async {
        guard let until, until <= Date() else { return }
        await auth.loadAppUser(for: auth.firebaseUser)
    }

    /// Reads the appeal again. When the admin approved it, Feature 1 reloads the account,
    /// sees it is active and opens the app.
    private func checkAgain() async {
        isChecking = true
        defer { isChecking = false }
        await load()
        if appeal?.status == .approved {
            await auth.loadAppUser(for: auth.firebaseUser)
        }
    }
}
