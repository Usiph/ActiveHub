//
//  ShareBadgeView.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import SwiftUI

struct ShareBadgeView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    @State private var model: ShareBadgeViewModel

    let badge: Badge
    var onShared: () -> Void

    init(badge: Badge, onShared: @escaping () -> Void = {}) {
        self.badge = badge
        self.onShared = onShared
        _model = State(initialValue: ShareBadgeViewModel(badge: badge))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // The badge that is attached to the post
                    HStack(spacing: 12) {
                        Image(systemName: badge.icon)
                            .foregroundStyle(Theme.brandPrimary)
                            .frame(width: 44, height: 44)
                            .background(Theme.brandTint, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("New badge")
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                            Text(badge.name)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                        }
                        Spacer()
                    }
                    .cardStyle()
                    .accessibilityElement(children: .combine)

                    Text("Your message")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    TextEditor(text: $model.text)
                        .frame(minHeight: 130)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border))

                    Text("\(model.text.count) / \(ShareBadgeViewModel.maxLength)")
                        .font(.footnote)
                        .foregroundStyle(model.text.count > ShareBadgeViewModel.maxLength ? Theme.dangerText : Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    Text("Who can see it")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    Picker("Who can see it", selection: $model.visibility) {
                        Text("Friends").tag("friends")
                        Text("Only me").tag("onlyMe")
                    }
                    .pickerStyle(.segmented)

                    if let message = model.errorMessage {
                        ErrorBanner(message: message)
                    }

                    Button {
                        Task { await post() }
                    } label: {
                        if model.isPosting {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Text("Post")
                        }
                    }
                    .buttonStyle(.main)
                    .disabled(!model.canPost)
                }
                .padding(Theme.screenPadding)
                .formWidth()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.bgScreen)
            .navigationTitle("Share badge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func post() async {
        guard let user = auth.appUser else { return }
        let saved = await model.post(userID: user.id,
                                     authorName: user.name.isEmpty ? "ActiveHub user" : user.name)
        if saved {
            onShared()
            dismiss()
        }
    }
}
