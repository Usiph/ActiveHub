//
//  GroupEventViews.swift
//  ActiveHub
//
//  Feature 8: group events from the Figma design: the Events tab, "Up next", CreateGroupEvent,
//  EventJoined and GroupMembersEvents.
//

import SwiftUI

// MARK: - One event in a list

// Saturday Park Loop
// Sat, Nov 21 · 9:00 AM · Riffa Park · 5 going        [Join]
struct EventRow: View {
    let event: GroupEvent
    let myId: String?
    let canDelete: Bool
    let onToggle: () -> Void
    let onDelete: () -> Void

    @State private var confirmDelete = false

    private var isGoing: Bool { event.isGoing(myId) }

    private var detail: String {
        var parts = [event.whenText]
        if let place = event.place { parts.append(place) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                Text(event.goingCount == 1 ? "1 going" : "\(event.goingCount) going")
                    .font(.caption)
                    .foregroundStyle(Theme.brandOnTint)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            Button(action: onToggle) {
                Label(isGoing ? "Going" : "Join", systemImage: isGoing ? "checkmark" : "plus")
                    .labelStyle(.titleAndIcon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isGoing ? Theme.brandOnTint : Theme.textInverse)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(isGoing ? Theme.brandTint : Theme.brandAccent, in: .rect(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isGoing ? "Going to \(event.title)" : "Join \(event.title)")
            .accessibilityHint(isGoing ? "Double tap to cancel" : "")
            .sensoryFeedback(.selection, trigger: isGoing)

            if canDelete {
                Menu {
                    Button("Delete event", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 36, height: 44)
                }
                .accessibilityLabel("Event options")
            }
        }
        .cardStyle()
        .confirmationDialog("Delete this event?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete event", role: .destructive, action: onDelete)
        } message: {
            Text("\(event.title) will be removed for everyone in the group.")
        }
    }
}

// UP NEXT · SATURDAY 9:00 AM
// Park loop · 3 km easy walk                   [Join event]
struct UpNextCard: View {
    let event: GroupEvent
    let isGoing: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Up next · \(event.upNextText)")
            Text(event.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            if let place = event.place {
                Label(place, systemImage: "mappin.and.ellipse")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            ActionButton(title: isGoing ? "You’re going  ✓" : "Join event", style: isGoing ? .soft : .primary,
                         action: onToggle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Plan a group event (Figma: CreateGroupEvent)

struct CreateGroupEventView: View {
    let viewModel: GroupDetailViewModel
    let onDone: () -> Void

    @State private var title = ""
    @State private var startsAt: Date
    @State private var place = ""
    @State private var showErrors = false
    @State private var isSaving = false

    init(viewModel: GroupDetailViewModel, onDone: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onDone = onDone
        // starts tomorrow at 9:00 so the date is already in the future
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        _startsAt = State(initialValue: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow)
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var dateIsInFuture: Bool { startsAt > Date() }

    private var titleError: String? {
        guard showErrors else { return nil }
        if trimmedTitle.count < 3 { return "Enter an event name (at least 3 characters)." }
        if trimmedTitle.count > 60 { return "Use 60 characters or fewer." }
        return nil
    }

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Plan a group event", subtitle: "Pick a date in the future")

            VStack(alignment: .leading, spacing: 6) {
                SectionLabel("Event name")
                TextField("e.g. Saturday park walk", text: $title)
                    .padding(14)
                    .foregroundStyle(Theme.textPrimary)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .stroke(titleError == nil ? Theme.border : Theme.dangerText))
                if let titleError {
                    Text(titleError)
                        .font(.footnote)
                        .foregroundStyle(Theme.dangerText)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                SectionLabel("Date & time")
                DatePicker("Date and time", selection: $startsAt, in: Date()...,
                           displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .stroke(dateIsInFuture ? Theme.border : Theme.dangerText))
                    .accessibilityLabel("Date and time")
                Text(dateIsInFuture ? "Choose a future date and time"
                                    : "Event date must be in the future.")
                    .font(.footnote)
                    .foregroundStyle(dateIsInFuture ? Theme.textSecondary : Theme.dangerText)
            }

            VStack(alignment: .leading, spacing: 6) {
                SectionLabel("Meeting place")
                TextField("Add a location (optional)", text: $place)
                    .padding(14)
                    .foregroundStyle(Theme.textPrimary)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
            }

            ActionButton(title: isSaving ? "Creating..." : "Create event", isEnabled: !isSaving) {
                create()
            }
        }
        .errorAlert(Binding(get: { viewModel.errorText }, set: { viewModel.errorText = $0 }))
    }

    private func create() {
        showErrors = true
        guard titleError == nil, dateIsInFuture else { return }
        isSaving = true
        Task {
            let saved = await viewModel.createEvent(title: title, startsAt: startsAt, place: place)
            isSaving = false
            if saved { onDone() }
        }
    }
}

// MARK: - You're going! (Figma: EventJoined)

struct EventJoinedView: View {
    let event: GroupEvent
    let onDone: () -> Void

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "You’re going!", subtitle: "We added this event to your group plans")

            VStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.title.bold())
                    .foregroundStyle(Theme.brandAccent)
                    .frame(width: 72, height: 72)
                    .background(Theme.brandTintSoft, in: .circle)
                    .accessibilityHidden(true)
                Text(event.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text([event.dayAndTime, event.place].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .cardStyle()
            .accessibilityElement(children: .combine)

            ActionButton(title: "Back to group", action: onDone)
        }
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: event.id)
    }
}

// MARK: - Members and upcoming events (Figma: GroupMembersEvents)

struct GroupMembersEventsView: View {
    let viewModel: GroupDetailViewModel

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: viewModel.group?.name ?? "Group", subtitle: "Members and upcoming events")

            SectionLabel("Upcoming events")
            if viewModel.events.isEmpty {
                Text("No upcoming events. Add one from the Events tab.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            }
            ForEach(viewModel.events) { event in
                EventRow(event: event, myId: viewModel.myId, canDelete: viewModel.canDelete(event),
                         onToggle: { Task { await viewModel.setGoing(event, going: !event.isGoing(viewModel.myId)) } },
                         onDelete: { Task { await viewModel.deleteEvent(event) } })
            }

            SectionLabel("Members  ·  \(viewModel.group?.memberCount ?? viewModel.members.count)")
            ForEach(viewModel.members) { member in
                HStack(spacing: 12) {
                    CommunityAvatar(name: member.name, size: 42)
                    Text(member.id == viewModel.group?.ownerId ? "\(member.name) · Organizer" : member.name)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                }
                .cardStyle()
                .accessibilityElement(children: .combine)
            }
        }
        .refreshable { await viewModel.load() }
        .errorAlert(Binding(get: { viewModel.errorText }, set: { viewModel.errorText = $0 }))
    }
}

#Preview("Event row") {
    let event = GroupEvent(id: "e1", groupId: "g1", title: "Saturday park walk",
                           startsAt: Date().addingTimeInterval(86_400 * 3), place: "Riffa Park",
                           createdBy: "maya", createdByName: "Maya Yusuf", attendeeIds: ["maya", "me"],
                           createdAt: Date())
    return VStack(spacing: 14) {
        EventRow(event: event, myId: "me", canDelete: true, onToggle: {}, onDelete: {})
        UpNextCard(event: event, isGoing: false) {}
    }
    .padding()
    .background(Theme.bgScreen)
}

#Preview("Plan event") {
    NavigationStack {
        CreateGroupEventView(viewModel: GroupDetailViewModel(groupId: "g1")) {}
    }
    .tint(Theme.accent)
}
