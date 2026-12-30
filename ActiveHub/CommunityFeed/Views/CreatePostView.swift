//
//  CreatePostView.swift
//  ActiveHub
//
//  Feature 8: compose and publish a community post (Figma: CreatePost, CreatePost_GroupAudience,
//  CreatePost_OnlyMe, CreatePost_Photo, PostShared). Photos are uploaded to Cloudinary.
//

import SwiftUI
import PhotosUI

struct CreatePostView: View {
    let viewModel: FeedViewModel
    let presetGroup: CommunityGroup?
    let startWithPhoto: Bool
    let onDone: () -> Void

    @State private var text = ""
    @State private var visibility: String
    @State private var selectedBadge: Badge?
    @State private var selectedWorkout: WorkoutSession?
    @State private var pickerItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var isLoadingPhoto = false
    @State private var showPhotoPicker = false
    @State private var didAutoOpenPhoto = false
    @State private var selectedGroupId: String?
    @State private var isPosting = false
    @State private var posted: Post?
    @State private var showShared = false
    @FocusState private var isEditorFocused: Bool

    // presetGroup is set when the post is started from inside a group
    init(viewModel: FeedViewModel, presetGroup: CommunityGroup? = nil, startWithPhoto: Bool = false,
         onDone: @escaping () -> Void) {
        self.viewModel = viewModel
        self.presetGroup = presetGroup
        self.startWithPhoto = startWithPhoto
        self.onDone = onDone
        _visibility = State(initialValue: presetGroup == nil ? "friends" : "group")
        _selectedGroupId = State(initialValue: presetGroup?.id)
    }

    private var trimmedCount: Int {
        text.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    private var hasContent: Bool {
        trimmedCount > 0 || image != nil || selectedBadge != nil || selectedWorkout != nil
    }

    private var canPost: Bool {
        guard hasContent, text.count <= 500, !isPosting, !isLoadingPhoto else { return false }
        return visibility != "group" || selectedGroup != nil
    }

    // the groups I can post to (the preset group counts even before the list has loaded)
    private var availableGroups: [CommunityGroup] {
        var groups = viewModel.myGroups
        if let presetGroup, !groups.contains(where: { $0.id == presetGroup.id }) {
            groups.append(presetGroup)
        }
        return groups
    }

    private var selectedGroup: CommunityGroup? {
        availableGroups.first { $0.id == selectedGroupId }
    }

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Create a post", subtitle: "Share a workout or badge")

            editor

            SectionLabel("Add to your post")
            attachmentChips
            photoPreview

            SectionLabel("Who can see this?")
            Picker("Who can see this?", selection: $visibility) {
                Text("Friends").tag("friends")
                Text("A group").tag("group")
                Text("Only me").tag("onlyMe")
            }
            .pickerStyle(.segmented)

            if visibility == "group" {
                groupPicker
            }
            if visibility == "friends" && !viewModel.sharesWithFriends {
                Text("Sharing with friends is turned off in your privacy settings, so friends can’t see this post yet.")
                    .font(.caption)
                    .foregroundStyle(Theme.dangerText)
            }

            Text(hasContent ? "Up to 500 characters"
                            : "Up to 500 characters · Add text, a workout, a badge, or a photo")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            ActionButton(title: isPosting ? "Posting..." : "Share post", isEnabled: canPost) {
                isEditorFocused = false
                publish()
            }
            .overlay {
                if isPosting {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(Theme.textInverse)
                            .padding(.trailing, 16)
                    }
                    .allowsHitTesting(false)
                }
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: image != nil)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: visibility)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isEditorFocused = false }
                    .fontWeight(.semibold)
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickerItem, matching: .images)
        .navigationDestination(isPresented: $showShared) {
            if let posted {
                PostSharedView(post: posted, viewModel: viewModel, onDone: onDone)
            }
        }
        .errorAlert(Binding(get: { viewModel.errorText }, set: { viewModel.errorText = $0 }))
        .task {
            await viewModel.loadAudience()
            chooseFirstGroupIfNeeded()
            if startWithPhoto && !didAutoOpenPhoto {
                didAutoOpenPhoto = true
                showPhotoPicker = true
            }
        }
        .onChange(of: visibility) { _, _ in chooseFirstGroupIfNeeded() }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            isLoadingPhoto = true
            Task {
                defer {
                    isLoadingPhoto = false
                    pickerItem = nil   // so the same photo can be chosen again
                }
                if let data = try? await item.loadTransferable(type: Data.self),
                   let picked = UIImage(data: data) {
                    image = picked
                } else {
                    viewModel.errorText = "That photo could not be loaded. Try another one."
                }
            }
        }
    }

    // MARK: - Parts

    private var editor: some View {
        VStack(alignment: .trailing, spacing: 6) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .focused($isEditorFocused)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 140)
                    .padding(8)
                    .foregroundStyle(Theme.textPrimary)
                    .disabled(isPosting)
                if text.isEmpty {
                    Text("What would you like to share?")
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(editorBorderColor, lineWidth: isEditorFocused || text.count > 500 ? 1.5 : 1)
            )

            Text("\(text.count)/500")
                .font(.caption)
                .foregroundStyle(text.count > 500 ? Theme.dangerText : Theme.textSecondary)
        }
    }

    private var editorBorderColor: Color {
        if text.count > 500 { return Theme.dangerText }
        return isEditorFocused ? Theme.brandPrimary : Theme.border
    }

    private var attachmentChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                badgeMenu
                workoutMenu
                Button {
                    isEditorFocused = false
                    showPhotoPicker = true
                } label: {
                    AttachChip(title: isLoadingPhoto ? "Loading..." : "Photo",
                               systemImage: "photo",
                               selected: image != nil,
                               isLoading: isLoadingPhoto)
                }
                .buttonStyle(.plain)
                .disabled(isPosting || isLoadingPhoto)
                .accessibilityAddTraits(image != nil ? .isSelected : [])
            }
        }
        .disabled(isPosting)
    }

    private var badgeMenu: some View {
        Menu {
            if selectedBadge != nil {
                Button("Remove badge", role: .destructive) { selectedBadge = nil }
            }
            ForEach(viewModel.earnedBadges) { badge in
                Button {
                    selectedBadge = badge
                    selectedWorkout = nil
                } label: {
                    Label(badge.name, systemImage: badge.icon)
                }
            }
        } label: {
            AttachChip(title: selectedBadge?.name ?? "Badge", systemImage: "rosette",
                       selected: selectedBadge != nil)
        }
        .disabled(viewModel.earnedBadges.isEmpty && selectedBadge == nil)
        .accessibilityLabel(selectedBadge.map { "Badge: \($0.name)" } ?? "Choose an earned badge")
    }

    private var workoutMenu: some View {
        Menu {
            if selectedWorkout != nil {
                Button("Remove workout", role: .destructive) { selectedWorkout = nil }
            }
            ForEach(viewModel.todayWorkouts) { workout in
                Button {
                    selectedWorkout = workout
                    selectedBadge = nil
                } label: {
                    Label(workout.name, systemImage: "figure.run")
                }
            }
        } label: {
            AttachChip(title: selectedWorkout?.name ?? "Workout", systemImage: "figure.run",
                       selected: selectedWorkout != nil)
        }
        .disabled(viewModel.todayWorkouts.isEmpty && selectedWorkout == nil)
        .accessibilityLabel(selectedWorkout.map { "Workout: \($0.name)" } ?? "Choose a workout completed today")
    }

    @ViewBuilder
    private var photoPreview: some View {
        if let image {
            ZStack(alignment: .topTrailing) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipShape(.rect(cornerRadius: Theme.cornerRadius))
                    .accessibilityLabel("Selected photo")
                Button {
                    self.image = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black.opacity(0.55))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Remove photo")
            }
        }
    }

    // the dropdown from Figma: "Weekend Walkers  ⌄"
    @ViewBuilder
    private var groupPicker: some View {
        if availableGroups.isEmpty {
            Text("You haven’t joined a group yet. Join or create one in the Groups tab, then share here.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .cardStyle()
        } else {
            Menu {
                ForEach(availableGroups) { group in
                    Button(group.name) { selectedGroupId = group.id }
                }
            } label: {
                HStack {
                    Image(systemName: "person.3.fill")
                        .foregroundStyle(Theme.brandPrimary)
                    Text(selectedGroup?.name ?? "Choose a group")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
            }
            .accessibilityLabel("Group for this post")
            .accessibilityValue(selectedGroup?.name ?? "None chosen")
        }
    }

    // MARK: - Actions

    private func chooseFirstGroupIfNeeded() {
        guard visibility == "group", selectedGroup == nil else { return }
        selectedGroupId = availableGroups.first?.id
    }

    private func publish() {
        guard canPost else { return }
        isPosting = true
        Task {
            let attachmentType = selectedBadge != nil ? "badge" : (selectedWorkout != nil ? "workout" : nil)
            let attachmentTitle = selectedBadge?.name ?? selectedWorkout?.name
            let attachmentDetail = selectedBadge?.requirement ?? selectedWorkout.map {
                "\($0.type.rawValue) · \($0.durationMinutes) min · \($0.calories) kcal"
            }
            let post = await viewModel.createPost(text: text, visibility: visibility,
                                                  attachmentType: attachmentType,
                                                  attachmentTitle: attachmentTitle,
                                                  attachmentDetail: attachmentDetail,
                                                  image: image,
                                                  group: visibility == "group" ? selectedGroup : nil)
            isPosting = false
            if let post {
                posted = post
                showShared = true
            }
        }
    }
}

// Rounded option under "Add to your post"
private struct AttachChip: View {
    let title: String
    let systemImage: String
    let selected: Bool
    var isLoading = false

    var body: some View {
        HStack(spacing: 6) {
            if isLoading {
                ProgressView()
                    .controlSize(.small)
            } else {
                Image(systemName: selected ? "checkmark" : systemImage)
            }
            Text(title)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(selected ? Theme.brandOnTint : Theme.textPrimary)
        .padding(.horizontal, 14)
        .frame(minHeight: 40)
        .background(selected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Theme.brandPrimary : Theme.border))
    }
}

// MARK: - Post shared (Figma: PostShared)

struct PostSharedView: View {
    let post: Post
    let viewModel: FeedViewModel
    let onDone: () -> Void

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Post shared", subtitle: "Your update is now in your community")

            VStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.title.bold())
                    .foregroundStyle(Theme.brandAccent)
                    .accessibilityHidden(true)
                if let groupName = post.groupName {
                    Text("Shared with \(groupName)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.brandOnTint)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .cardStyle()

            VStack(alignment: .leading, spacing: 8) {
                SectionLabel("Your post · Just now")
                if !post.text.isEmpty {
                    Text(post.text)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                }
                if let urlText = post.photoUrl, let url = URL(string: urlText) {
                    PostPhotoView(url: url, accessibilityLabel: "Your shared photo")
                }
                Button("Delete post", role: .destructive) {
                    Task {
                        await viewModel.delete(post)
                        onDone()
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.dangerText)
                .frame(minHeight: 44)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()

            ActionButton(title: "Back to community", action: onDone)
        }
        .navigationBarBackButtonHidden()
    }
}

#Preview {
    NavigationStack {
        CreatePostView(viewModel: FeedViewModel()) {}
    }
    .tint(Theme.accent)
}

#Preview("Group") {
    NavigationStack {
        CreatePostView(viewModel: FeedViewModel(), presetGroup: CommunitySampleData.group) {}
    }
    .tint(Theme.accent)
}
