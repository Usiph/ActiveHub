import SwiftUI

// group chat for the people in one challenge, new messages show up live
struct ChallengeChatView: View {
    @State private var viewModel: ChallengeChatViewModel
    @FocusState private var isTyping: Bool

    @ScaledMetric private var avatarSize = 30.0

    init(challenge: Challenge) {
        _viewModel = State(initialValue: ChallengeChatViewModel(challenge: challenge))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 6) {
                    if viewModel.messages.isEmpty {
                        emptyState
                    }

                    ForEach(viewModel.groups) { group in
                        Text(viewModel.dayTitle(group.day))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Theme.bgCard, in: .capsule)
                            .padding(.vertical, 8)

                        ForEach(group.messages) { message in
                            bubble(message, showName: viewModel.showsName(message, in: group.messages))
                                .id(message.id)
                        }
                    }
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.vertical, 8)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            // jump to the newest message when one arrives
            .onChange(of: viewModel.messages.last?.id) {
                withAnimation { proxy.scrollTo(viewModel.messages.last?.id, anchor: .bottom) }
            }
            .onAppear {
                proxy.scrollTo(viewModel.messages.last?.id, anchor: .bottom)
            }
        }
        .background(Theme.bgScreen)
        .safeAreaInset(edge: .bottom) {
            inputBar
        }
        .navigationTitle("Challenge Chat")
        .navigationBarTitleDisplayMode(.inline)
        // more room for messages, the typing bar sits at the bottom instead of the tabs
        .hidesTabBar()
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text("Challenge Chat").font(.headline)
                    Text(viewModel.challenge.title)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .onAppear { viewModel.startListening() }
        .onDisappear { viewModel.stopListening() }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Bubbles

    private func bubble(_ message: ChatMessage, showName: Bool) -> some View {
        let isMine = message.senderID == viewModel.myID

        return HStack(alignment: .bottom, spacing: 8) {
            if isMine {
                Spacer(minLength: 50)
            } else {
                // first letter of the name, only on the first message in a row
                Text(String(message.senderName.prefix(1)).uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.brandOnTint)
                    .frame(width: avatarSize, height: avatarSize)
                    .background(Theme.brandTint, in: .circle)
                    .opacity(showName ? 1 : 0)
            }

            VStack(alignment: isMine ? .trailing : .leading, spacing: 2) {
                if showName {
                    Text(message.senderName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                }
                Text(message.text)
                    .font(.body)
                    .foregroundStyle(isMine ? Theme.textInverse : Theme.textPrimary)
                Text(message.sentAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(isMine ? Theme.textInverse.opacity(0.8) : Theme.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isMine ? Theme.brandAccent : Theme.bgCard,
                        in: .rect(cornerRadius: 16))

            if !isMine {
                Spacer(minLength: 50)
            }
        }
        .padding(.top, showName ? 6 : 0)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(isMine ? "You" : message.senderName): \(message.text)")
    }

    // MARK: - Typing

    private var inputBar: some View {
        VStack(spacing: 0) {
            Divider()
            if viewModel.canChat {
                HStack(alignment: .bottom, spacing: 10) {
                    TextField("Message", text: $viewModel.draft, axis: .vertical)
                        .lineLimit(1...5)
                        .focused($isTyping)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Theme.bgCard, in: .rect(cornerRadius: 20))
                        .overlay(alignment: .bottomTrailing) {
                            if let count = viewModel.countText {
                                Text(count)
                                    .font(.caption2)
                                    .foregroundStyle(viewModel.draft.count > ChallengeChatViewModel.maxLength
                                                     ? Theme.dangerText : Theme.textSecondary)
                                    .padding(6)
                            }
                        }

                    Button {
                        Task { await viewModel.send() }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(viewModel.canSend ? Theme.brandAccent : Theme.textSecondary.opacity(0.4))
                    }
                    .disabled(!viewModel.canSend)
                    .accessibilityLabel("Send")
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.vertical, 8)
                .frame(maxWidth: 700)
            } else {
                Label("This challenge has ended, so the chat is read only.", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(12)
            }
        }
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40))
                .foregroundStyle(Theme.brandPrimary)
            Text("No messages yet")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("Say hi and cheer on your friends!")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.top, 60)
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

#Preview("Light") {
    NavigationStack {
        ChallengeChatView(challenge: Challenge.samples[0])
    }
}

#Preview("Dark") {
    NavigationStack {
        ChallengeChatView(challenge: Challenge.samples[0])
    }
    .preferredColorScheme(.dark)
}
