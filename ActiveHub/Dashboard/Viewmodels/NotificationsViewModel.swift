
import Foundation
import SwiftUI
import Combine

@MainActor
final class NotificationsViewModel: ObservableObject {

    @Published var notifications: [AppNotification] = [
        AppNotification(
            title: "Welcome to ActiveHub!",
            message: "Start tracking your fitness journey today.",
            icon: "hand.wave.fill"
        )
    ]

    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service = NotificationService()

    var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    // MARK: - Load Notifications

    func load() async {
        guard service.isAvailable else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let wellness = WellnessGoalsViewModel()
            await wellness.load()

            await checkGoalAchievements(wellness)

            notifications = try await service.loadNotifications()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Check Goal Achievements

    private func checkGoalAchievements(
        _ wellness: WellnessGoalsViewModel
    ) async {

        let today = Calendar.current.startOfDay(for: .now)
            .formatted(.iso8601.year().month().day())

        if wellness.today.waterLitres >= wellness.goals.waterLitres {
            await createGoalNotification(
                id: "\(today)-water-goal",
                title: "Water Goal Completed!",
                message: "You've reached your daily water goal. Great work!",
                icon: "drop.fill"
            )
        }

        if wellness.today.steps >= wellness.goals.steps {
            await createGoalNotification(
                id: "\(today)-steps-goal",
                title: "Step Goal Completed!",
                message: "You've reached your daily step goal. Keep moving!",
                icon: "figure.walk"
            )
        }

        if wellness.today.sleepHours >= wellness.goals.sleepHours {
            await createGoalNotification(
                id: "\(today)-sleep-goal",
                title: "Sleep Goal Completed!",
                message: "You've reached your sleep goal. Well done!",
                icon: "moon.fill"
            )
        }
    }

    private func createGoalNotification(
        id: String,
        title: String,
        message: String,
        icon: String
    ) async {

        do {
            try await service.addNotification(
                id: id,
                title: title,
                message: message,
                icon: icon
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Mark One as Read

    func markAsRead(_ notification: AppNotification) {
        guard !notification.isRead else { return }

        if let index = notifications.firstIndex(
            where: { $0.id == notification.id }
        ) {
            notifications[index].isRead = true
        }

        guard service.isAvailable else { return }

        Task {
            do {
                try await service.markAsRead(notification)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Mark All as Read

    func markAllAsRead() {
        guard unreadCount > 0 else { return }

        for index in notifications.indices {
            notifications[index].isRead = true
        }

        guard service.isAvailable else { return }

        Task {
            do {
                try await service.markAllAsRead()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
