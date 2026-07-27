import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.dismiss) private var dismiss
    @FocusState private var inputFocused: Bool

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
                                    onUndo: { viewModel.undo(message) }
                                )
                                .id(message.id)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: viewModel.messages.count) { _, _ in
                        if let last = viewModel.messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                Divider()

                HStack(spacing: 10) {
                    TextField(localization.strings.chatInputPlaceholder, text: $viewModel.draftText)
                        .focused($inputFocused)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        viewModel.sendDraft()
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }
                    .disabled(viewModel.draftText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(12)
            }
            .navigationTitle(localization.strings.chatTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(localization.strings.cancel) { dismiss() }
                }
            }
        }
    }
}
