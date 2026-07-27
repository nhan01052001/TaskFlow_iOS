import SwiftUI

struct ChatMessageRow: View {
    let message: ChatMessage
    let strings: AppStrings
    let onUndo: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack {
            if message.isFromUser { Spacer(minLength: 40) }

            VStack(alignment: message.isFromUser ? .trailing : .leading, spacing: 6) {
                Text(message.text)
                    .font(.system(size: 15))
                    .foregroundStyle(message.isFromUser ? Color.white : (colorScheme == .dark ? .white : Color.tfOnSurface))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(message.isFromUser ? Color.tfPrimaryContainer : (colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant))
                    )

                if message.actionType != nil, message.relatedEntityId != nil {
                    Button(action: onUndo) {
                        Text(strings.chatUndo)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.tfError)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !message.isFromUser { Spacer(minLength: 40) }
        }
    }
}
