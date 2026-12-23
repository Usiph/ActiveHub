//
//  NotificationsView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//


import SwiftUI

struct NotificationsView: View {
    @State private var notifications = [
        AppNotification(
            title: "Welcome to ActiveHub!",
            message: "Start tracking your fitness journey today.",
            icon: "hand.wave.fill"
        ),
        AppNotification(
            title: "Daily Goal Reminder",
            message: "You're getting closer to your daily water goal.",
            icon: "drop.fill"
        ),
        AppNotification(
            title: "Workout Reminder",
            message: "Don't forget to complete your planned workout.",
            icon: "dumbbell.fill",
            isRead: true
        ),
        AppNotification(
            title: "Weekly Progress",
            message: "Check out your activity and progress this week.",
            icon: "chart.bar.fill",
            isRead: true
        )
    ]

    private var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    var body: some View {
        List {
            Section {
                ForEach(notifications) { notification in
                    notificationRow(notification)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            markAsRead(notification)
                        }
                }
            } header: {
                HStack {
                    Text("Recent")
                    Spacer()
                    Text("\(unreadCount) unread")
                        .textCase(nil)
                }
            }
        }
        .overlay {
            if notifications.isEmpty {
                ContentUnavailableView(
                    "No Notifications",
                    systemImage: "bell",
                    description: Text("You're all caught up!")
                )
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Mark all read") {
                    markAllAsRead()
                }
                .disabled(unreadCount == 0)
            }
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

                    Spacer()

                    if !notification.isRead {
                        Circle()
                            .fill(Theme.accent)
                            .frame(width: 8, height: 8)
                    }
                }

                Text(notification.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(notification.time, style: .relative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .opacity(notification.isRead ? 0.7 : 1)
    }

    private func markAsRead(_ notification: AppNotification) {
        guard let index = notifications.firstIndex(
            where: { $0.id == notification.id }
        ) else { return }

        notifications[index].isRead = true
    }

    private func markAllAsRead() {
        for index in notifications.indices {
            notifications[index].isRead = true
        }
    }
}

#Preview {
    NavigationStack {
        NotificationsView()
    }
}
