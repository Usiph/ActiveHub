//
//  RemindersVoew.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Reminders: the one place where all reminder times are set.
// Other features only switch their own reminders on or off and link here.
struct RemindersView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var workoutReminders = false
    @State private var workoutLeadMinutes = 30
    @State private var waterReminders = false
    @State private var waterIntervalHours = 2
    @State private var waterStart = Date()
    @State private var checkInReminder = false
    @State private var checkInTime = Date()
    @State private var weighInDay = 1
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if auth.appUser?.remindersAllowed == false {
                    Label("Reminders are off in your privacy choices. Switch them on here to use them.",
                          systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.brandOnTint)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                }

                // Workouts
                VStack(spacing: 0) {
                    toggle("Workout reminders", "dumbbell", $workoutReminders)
                    if workoutReminders {
                        Divider()
                        row("Remind me before") {
                            Picker("Lead time", selection: $workoutLeadMinutes) {
                                ForEach([10, 15, 30, 60], id: \.self) { minutes in
                                    Text("\(minutes) min").tag(minutes)
                                }
                            }
                            .tint(Theme.brandPrimary)
                        }
                    }
                }
                .cardStyle()

                // Water
                VStack(spacing: 0) {
                    toggle("Water reminders", "drop.fill", $waterReminders)
                    if waterReminders {
                        Divider()
                        row("Every") {
                            Picker("Interval", selection: $waterIntervalHours) {
                                ForEach([1, 2, 3, 4], id: \.self) { hours in
                                    Text(hours == 1 ? "1 hour" : "\(hours) hours").tag(hours)
                                }
                            }
                            .tint(Theme.brandPrimary)
                        }
                        Divider()
                        row("First one at") {
                            DatePicker("Start time", selection: $waterStart, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                    }
                }
                .cardStyle()

                // Daily check-in
                VStack(spacing: 0) {
                    toggle("Daily check-in", "checkmark.circle", $checkInReminder)
                    if checkInReminder {
                        Divider()
                        row("Time") {
                            DatePicker("Check-in time", selection: $checkInTime, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                    }
                }
                .cardStyle()

                // Weekly weigh-in
                VStack(spacing: 0) {
                    row("Weigh-in day") {
                        Picker("Weigh-in day", selection: $weighInDay) {
                            ForEach(1...7, id: \.self) { day in
                                Text(Calendar.current.weekdaySymbols[day - 1]).tag(day)
                            }
                        }
                        .tint(Theme.brandPrimary)
                    }
                }
                .cardStyle()

                if let errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                Button {
                    Task { await save() }
                } label: {
                    if isSaving {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Save")
                    }
                }
                .buttonStyle(.main)
                .disabled(isSaving)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    private func toggle(_ title: String, _ icon: String, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Label {
                Text(title).foregroundStyle(Theme.textPrimary)
            } icon: {
                Image(systemName: icon).foregroundStyle(Theme.brandPrimary)
            }
        }
        .tint(Theme.brandAccent)
    }

    private func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            content()
        }
        .padding(.vertical, 6)
    }

    // Time helpers (times are saved as minutes after midnight)

    private func date(fromMinutes minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
    }

    private func minutes(from date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    private func load() {
        guard let user = auth.appUser else { return }
        workoutReminders = user.workoutReminders
        workoutLeadMinutes = user.workoutLeadMinutes
        waterReminders = user.waterReminders
        waterIntervalHours = user.waterIntervalHours
        waterStart = date(fromMinutes: user.waterStartMinutes)
        checkInReminder = user.dailyCheckInReminder
        checkInTime = date(fromMinutes: user.checkInMinutes)
        weighInDay = user.weighInDay
    }

    private func save() async {
        guard var user = auth.appUser else { return }
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        user.workoutReminders = workoutReminders
        user.workoutLeadMinutes = workoutLeadMinutes
        user.waterReminders = waterReminders
        user.waterIntervalHours = waterIntervalHours
        user.waterStartMinutes = minutes(from: waterStart)
        user.dailyCheckInReminder = checkInReminder
        user.checkInMinutes = minutes(from: checkInTime)
        user.weighInDay = weighInDay
        // Any reminder switched on means reminders are allowed
        user.remindersAllowed = workoutReminders || waterReminders || checkInReminder || user.remindersAllowed

        do {
            try await auth.save(user)
            dismiss()
        } catch {
            errorMessage = "We could not save your reminders. Try again"
        }
    }
}

#Preview {
    NavigationStack {
        RemindersView()
    }
    .environment(AuthViewModel())
}
