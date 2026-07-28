import SwiftUI

struct TypingIndicatorRow: View {
    @Environment(\.colorScheme) var colorScheme
    @State private var phase = 0

    private let timer = Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .frame(width: 6, height: 6)
                        .opacity(phase == index ? 1 : 0.3)
                }
            }
            .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant)
            )
            .onReceive(timer) { _ in
                phase = (phase + 1) % 3
            }

            Spacer(minLength: 40)
        }
    }
}
