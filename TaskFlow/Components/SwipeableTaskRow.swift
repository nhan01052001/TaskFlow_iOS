import SwiftUI

struct SwipeableTaskRow<Content: View>: View {
    let onDelete: () -> Void
    let content: () -> Content

    @State private var offset: CGFloat = 0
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
                .simultaneousGesture(
                    DragGesture(minimumDistance: 15, coordinateSpace: .local)
                        .onChanged { value in
                            // Chỉ xử lý swipe ngang (góc < 45 độ)
                            let horizontal = abs(value.translation.width)
                            let vertical = abs(value.translation.height)
                            guard horizontal > vertical else { return }

                            let translation = value.translation.width
                            if translation < 0 {
                                offset = max(-deleteWidth, translation)
                            } else if offset < 0 {
                                offset = min(0, offset + translation)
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
    }
}
