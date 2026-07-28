import SwiftUI

struct ChatMessageRow: View {
    let message: ChatMessage
    let strings: AppStrings
    let language: String
    let onUndo: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.isFromUser { Spacer(minLength: 40) }

            if !message.isFromUser { avatar }

            VStack(alignment: message.isFromUser ? .trailing : .leading, spacing: 4) {
                if !message.isFromUser {
                    Text(strings.chatTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 0) {
                    Text(message.text)
                        .font(.system(size: 15))
                        .foregroundStyle(message.isFromUser ? Color.tfOnSurface : (colorScheme == .dark ? .white : Color.tfOnSurface))
                        .padding(.horizontal, 14)
                        .padding(.top, 10)
                        .padding(.bottom, message.isFromUser ? 10 : 8)

                    if !message.isFromUser {
                        Divider()
                            .padding(.horizontal, 14)
                        Button {
                            SpeechSynthesizer.shared.speak(message.text, language: language)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "speaker.wave.2.fill")
                                Text(strings.chatReadAloudAction)
                            }
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.tfPrimaryContainer)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(message.isFromUser ? Color.tfPrimaryLight : (colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant))
                )

                if message.actionType != nil, message.relatedEntityId != nil {
                    Button(action: onUndo) {
                        Text(strings.chatUndo)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.tfError)
                    }
                    .buttonStyle(.plain)
                }

                if message.isFromUser {
                    Text(strings.chatSeenAt(message.createdAt.formatted(as: "HH:mm")))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            if !message.isFromUser { Spacer(minLength: 40) }
        }
    }

    private var avatar: some View {
        Circle()
            .fill(Color.tfPrimaryContainer)
            .frame(width: 28, height: 28)
            .overlay(
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
            )
    }
}
