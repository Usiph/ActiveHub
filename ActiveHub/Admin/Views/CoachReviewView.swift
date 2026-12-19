import SwiftUI

/// "Coach review": the applicant's details and certificate, then Approve or Reject.
struct CoachReviewView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let request: CoachRequest

    @State private var showReject = false
    @State private var isWorking = false
    @State private var decision: CoachStatus?

    var body: some View {
        Group {
            switch decision {
            case .some(.approved):
                AdminResultView(tag: "Coach approved", tagStyle: .success,
                                title: "\(request.name) approved",
                                message: "\(request.name) can now sign in as a Coach and use the coaching features.",
                                buttonTitle: "Back to coach approvals") { dismiss() }
            case .some(.rejected):
                AdminResultView(tag: "Rejected", tagStyle: .danger,
                                title: "\(request.name) rejected",
                                message: "The rejection reason has been recorded. \(request.name) will see it on the coach application status screen and can apply again.",
                                buttonTitle: "Back to coach approvals") { dismiss() }
            default:
                content
            }
        }
        .navigationTitle("Coach review")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        AdminAvatar(name: request.name)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(request.name)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text(request.email)
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        AdminStatusTag(text: "Pending", style: .warning)
                    }
                    Divider()
                    detailRow("Specialty", request.specialty)
                    detailRow("Experience", request.yearsExperience == 1 ? "1 year" : "\(request.yearsExperience) years")
                    if let submittedAt = request.submittedAt {
                        detailRow("Submitted", AdminFormat.day(submittedAt))
                    }
                }
                .cardStyle()

                certificate

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                Button {
                    Task { await approve() }
                } label: {
                    if isWorking {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Approve")
                    }
                }
                .buttonStyle(.main)
                .disabled(isWorking)

                Button("Reject") { showReject = true }
                    .buttonStyle(.outline)
                    .disabled(isWorking)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .sheet(isPresented: $showReject) {
            RejectCoachSheet(request: request) {
                decision = .rejected
            }
            .environment(admin)
        }
    }

    /// The uploaded certificate: a picture when it is an image, otherwise a link to open it.
    private var certificate: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Certificate")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)

            if let url = request.certificateURL, request.certificateIsImage {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 160)
                }
                .clipShape(.rect(cornerRadius: Theme.cornerRadius))
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "doc")
                        .font(.title2)
                        .foregroundStyle(Theme.textSecondary)
                    Text(request.certificateName)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
                .background(Theme.bgScreen, in: .rect(cornerRadius: Theme.cornerRadius))
            }

            if let url = request.certificateURL {
                Link(destination: url) {
                    Label("Open certificate", systemImage: "arrow.up.right.square")
                        .font(.footnote.weight(.semibold))
                }
                .tint(Theme.brandPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(Theme.textPrimary)
        }
        .font(.subheadline)
    }

    private func approve() async {
        isWorking = true
        defer { isWorking = false }
        if await admin.approve(request) {
            decision = .approved
        }
    }
}
