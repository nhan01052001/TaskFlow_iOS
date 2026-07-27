import SwiftUI

struct ChatBubbleView: View {
    @Binding var showChat: Bool
    @State private var position: CGPoint
    @GestureState private var dragOffset: CGSize = .zero

    private static let positionKey = "chat_bubble_position"
    private static let bounds = UIScreen.main.bounds

    init(showChat: Binding<Bool>) {
        self._showChat = showChat
        if let data = UserDefaults.standard.data(forKey: Self.positionKey),
           let point = try? JSONDecoder().decode(CGPoint.self, from: data) {
            self._position = State(initialValue: point)
        } else {
            self._position = State(initialValue: CGPoint(x: Self.bounds.width - 40, y: Self.bounds.height - 200))
        }
    }

    var body: some View {
        Circle()
            .fill(Color.tfPrimaryContainer)
            .frame(width: 56, height: 56)
            .shadow(color: Color.tfPrimaryContainer.opacity(0.45), radius: 10, x: 0, y: 5)
            .overlay(
                Image(systemName: "message.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(.white)
            )
            .position(x: position.x + dragOffset.width, y: position.y + dragOffset.height)
            .gesture(
                DragGesture()
                    .updating($dragOffset) { value, state, _ in
                        state = value.translation
                    }
                    .onEnded { value in
                        var newPosition = CGPoint(
                            x: position.x + value.translation.width,
                            y: position.y + value.translation.height
                        )
                        newPosition.x = min(max(newPosition.x, 28), Self.bounds.width - 28)
                        newPosition.y = min(max(newPosition.y, 28), Self.bounds.height - 28)
                        position = newPosition
                        if let data = try? JSONEncoder().encode(newPosition) {
                            UserDefaults.standard.set(data, forKey: Self.positionKey)
                        }
                    }
            )
            .onTapGesture {
                showChat = true
            }
    }
}
