import SwiftUI
import Lottie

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
        GeometryReader { geometry in
            Circle()
                .fill(Color.tfPrimaryContainer)
                .frame(width: 56, height: 56)
                .shadow(color: Color.tfPrimaryContainer.opacity(0.45), radius: 10, x: 0, y: 5)
                .overlay(
                    LottieView(animation: .named("chatbot"))
                        .playing(loopMode: .loop)
                        .frame(width: 44, height: 44)
                )
                .position(x: position.x + dragOffset.width, y: position.y + dragOffset.height)
                .gesture(
                    DragGesture()
                        .updating($dragOffset) { value, state, _ in
                            state = value.translation
                        }
                        .onEnded { value in
                            let newPosition = Self.clampedPosition(
                                current: position,
                                translation: value.translation,
                                containerSize: geometry.size
                            )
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

    /// Clamps the bubble's post-drag position so it stays fully within the
    /// actual container it is rendered in (as reported by `GeometryReader`),
    /// rather than the full physical screen — which can be larger than the
    /// visible container once safe areas / tab bars are accounted for and
    /// would otherwise let the bubble be dragged off-screen permanently.
    static func clampedPosition(current: CGPoint, translation: CGSize, containerSize: CGSize) -> CGPoint {
        var newPosition = CGPoint(
            x: current.x + translation.width,
            y: current.y + translation.height
        )
        let minX: CGFloat = 28
        let minY: CGFloat = 28
        let maxX = max(minX, containerSize.width - 28)
        let maxY = max(minY, containerSize.height - 28)
        newPosition.x = min(max(newPosition.x, minX), maxX)
        newPosition.y = min(max(newPosition.y, minY), maxY)
        return newPosition
    }
}
