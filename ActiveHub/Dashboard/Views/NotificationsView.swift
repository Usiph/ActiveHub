//
//  NotificationsView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//


import Foundation
import SwiftUI

struct NotificationsView: View {

    @ObservedObject var viewModel: NotificationsViewModel

    var body: some View {
        List {
            Section {
                ForEach(viewModel.notifications) { notification in
                    notificationRow(notification)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.markAsRead(notification)
                        }
                }
            } header: {
                HStack {
                    Text("Recent")

                    Spacer()

                    Text("\(viewModel.unreadCount) unread")
                        .textCase(nil)
                }
            }
        }
        .overlay {
            if viewModel.notifications.isEmpty && !viewModel.isLoading {
                ContentUnavailableView(
                    "No Notifications",
                    systemImage: "bell",
                    description: Text("You're all caught up!")
                )
            }

            if viewModel.isLoading {
                ProgressView()
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Mark all read") {
                    viewModel.markAllAsRead()
                }
                .disabled(viewModel.unreadCount == 0)
            }
        }
        .task {
            await viewModel.load()
        }
        .alert(
            "Notifications",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: {
                    if !$0 {
                        viewModel.errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func notificationRow(
        _ notification: AppNotification
    ) -> some View {

        HStack(alignment: .top, spacing: 14) {

            Image(systemName: notification.icon)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 42, height: 42)
                .background(Theme.accent.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 5) {

                HStack {
                    Text(notification.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Spacer()

                    if !notification.isRead {
                        Circle()
                            .fill(Theme.accent)
                            .frame(width: 8, height: 8)
                    }
                }

                Text(notification.message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                Text(notification.time, style: .relative)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.vertical, 6)
        .opacity(notification.isRead ? 0.7 : 1)
    }
}
