import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @ObservedObject private var networkMonitor = NetworkMonitor.shared
    @StateObject private var speechRecognizer = SpeechRecognizer()
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.dismiss) private var dismiss
    @FocusState private var inputFocused: Bool
    @State private var isMicPressed = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(viewModel.messages) { message in
                                ChatMessageRow(
                                    message: message,
                                    strings: localization.strings,
                                    language: localization.language,
                                    onUndo: { viewModel.undo(message) }
                                )
                                .id(message.id)
                            }

                            if viewModel.isWaitingForReply {
                                TypingIndicatorRow()
                                    .id(Self.typingIndicatorID)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: viewModel.messages.count) { _, _ in
                        scrollToBottom(proxy)
                    }
                    .onChange(of: viewModel.isWaitingForReply) { _, _ in
                        scrollToBottom(proxy)
                    }
                    .onChange(of: inputFocused) { _, focused in
                        guard focused else { return }
                        // Wait for the keyboard's own slide-up animation
                        // (~0.25s) to finish resizing the ScrollView before
                        // re-anchoring to the bottom, otherwise we scroll
                        // against the pre-keyboard layout and undershoot.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            scrollToBottom(proxy)
                        }
                    }
                    .onAppear {
                        DispatchQueue.main.async { scrollToBottom(proxy, animated: false) }
                    }
                }

                Divider()

                if speechRecognizer.isRecording {
                    Text(speechRecognizer.transcript.isEmpty ? localization.strings.chatListeningPlaceholder : speechRecognizer.transcript)
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.opacity)
                }

                HStack(spacing: 10) {
                    autoReadToggle

                    HStack(spacing: 8) {
                        micButton

                        // axis: .vertical lets the field grow with the text
                        // and turns Return into a soft newline instead of
                        // trying to submit, so longer messages don't get cut
                        // off or fire send on every line break.
                        TextField(localization.strings.chatInputPlaceholder, text: $viewModel.draftText, axis: .vertical)
                            .focused($inputFocused)
                            .textFieldStyle(.plain)
                            .lineLimit(1...5)
                            .disabled(speechRecognizer.isRecording)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Capsule().fill(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant)
                    )

                    Button {
                        viewModel.sendDraft()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color.tfPrimaryContainer))
                    }
                    .disabled(viewModel.draftText.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(viewModel.draftText.trimmingCharacters(in: .whitespaces).isEmpty ? 0.4 : 1)
                }
                .padding(12)
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationTitle(localization.strings.chatTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if GeminiClient.isConfigured {
                        aiToggle
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(localization.strings.cancel) { dismiss() }
                }
            }
            .onDisappear {
                SpeechSynthesizer.shared.stop()
            }
        }
    }

    private var micButton: some View {
        Image(systemName: speechRecognizer.isRecording ? "mic.fill" : "mic")
            .font(.system(size: 18))
            .foregroundStyle(speechRecognizer.isRecording ? Color.tfError : Color.tfPrimaryContainer)
            .padding(8)
            .background(
                Circle().fill(speechRecognizer.isRecording ? Color.tfError.opacity(0.15) : Color.clear)
            )
            .scaleEffect(speechRecognizer.isRecording ? 1.15 : 1)
            .animation(.easeInOut(duration: 0.2), value: speechRecognizer.isRecording)
            .contentShape(Circle())
            // A zero-distance DragGesture claims every touch in its frame
            // immediately, which put it in contention with the system's own
            // gesture arbitration (surfaced as "System gesture gate timed
            // out") for touches near the adjacent TextField/keyboard.
            // onLongPressGesture's press/release tracking is the idiomatic
            // SwiftUI mechanism for a push-to-talk button and doesn't fight
            // the system for touch priority the same way.
            .onLongPressGesture(minimumDuration: .infinity, maximumDistance: 50, perform: {}, onPressingChanged: { pressing in
                guard pressing != isMicPressed else { return }
                isMicPressed = pressing
                if pressing {
                    beginVoiceInput()
                } else {
                    endVoiceInput()
                }
            })
    }

    private func beginVoiceInput() {
        inputFocused = false
        _Concurrency.Task {
            let authorized = await speechRecognizer.requestAuthorization()
            guard authorized else { return }
            let locale = Locale(identifier: localization.language == "vi" ? "vi-VN" : "en-US")
            speechRecognizer.startRecording(locale: locale)
        }
    }

    private func endVoiceInput() {
        guard speechRecognizer.isRecording else { return }
        let text = speechRecognizer.stopRecording()
        guard !text.isEmpty else { return }
        viewModel.send(text)
    }

    private var aiToggle: some View {
        Toggle(isOn: $viewModel.isAIEnabled) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                Text(localization.strings.chatAIToggleLabel)
                    .font(.system(size: 13, weight: .medium))
            }
        }
        .toggleStyle(.button)
        .tint(Color.tfPrimaryContainer)
        .disabled(!networkMonitor.isConnected)
        .opacity(networkMonitor.isConnected ? 1 : 0.5)
        .help(networkMonitor.isConnected ? "" : localization.strings.chatAIOfflineHint)
    }

    private var autoReadToggle: some View {
        Button {
            viewModel.isAutoReadEnabled.toggle()
        } label: {
            Image(systemName: viewModel.isAutoReadEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.system(size: 18))
                .foregroundStyle(viewModel.isAutoReadEnabled ? Color.tfPrimaryContainer : .secondary)
                .padding(8)
                .background(
                    Circle().fill(viewModel.isAutoReadEnabled ? Color.tfPrimaryContainer.opacity(0.15) : Color.clear)
                )
        }
        .accessibilityLabel(localization.strings.chatAutoReadToggleLabel)
    }

    private static let typingIndicatorID = "typing-indicator"

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        let targetID: AnyHashable? = viewModel.isWaitingForReply
            ? Self.typingIndicatorID
            : viewModel.messages.last?.id
        guard let targetID else { return }
        if animated {
            withAnimation { proxy.scrollTo(targetID, anchor: .bottom) }
        } else {
            proxy.scrollTo(targetID, anchor: .bottom)
        }
    }
}
