import SwiftUI

struct SwipeableTaskRow<Content: View>: View {
    let onDelete: () -> Void
    let content: () -> Content

    @State private var offset: CGFloat = 0
    @State private var isDragging = false
    private let deleteWidth: CGFloat = 80

    var body: some View {
        ZStack(alignment: .trailing) {
            // Delete background
            HStack {
                Spacer()
                Button(action: {
                    withAnimation(.spring(response: 0.3)) {
                        offset = 0
                    }
                    onDelete()
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 18, weight: .semibold))
                        Text("Xóa")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.white)
                    .frame(width: deleteWidth)
                }
                .frame(width: max(0, -offset))
                .background(Color(hex: "#B91C1C"))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            content()
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { value in
                            let translation = value.translation.width
                            if translation < 0 {
                                offset = max(-deleteWidth - 20, translation)
                            } else if offset < 0 {
                                offset = min(0, offset + translation * 0.3)
                            }
                        }
                        .onEnded { value in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                if offset < -deleteWidth * 0.5 {
                                    offset = -deleteWidth
                                } else {
                                    offset = 0
                                }
                            }
                        }
                )
        }
        .clipped()
        .animation(.spring(response: 0.3), value: offset)
    }
}
