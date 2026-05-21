import SwiftUI

struct WheelTimePicker: View {
    @Binding var selectedHour: Int
    @Binding var selectedMinute: Int

    var body: some View {
        HStack(spacing: 0) {
            InfiniteWheelPicker(
                items: Array(0...23).map { String(format: "%02d", $0) },
                selected: $selectedHour
            )
            .frame(width: 80)

            Text(":")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color.tfPrimaryContainer)
                .padding(.horizontal, 4)

            InfiniteWheelPicker(
                items: stride(from: 0, to: 60, by: 5).map { String(format: "%02d", $0) },
                selected: $selectedMinute,
                step: 5
            )
            .frame(width: 80)
        }
        .frame(height: 180)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
    }
}

struct InfiniteWheelPicker: View {
    let items: [String]
    @Binding var selected: Int
    var step: Int = 1

    @State private var dragOffset: CGFloat = 0
    @State private var baseIndex: Int = 0
    private let itemHeight: CGFloat = 50
    private let visibleItems = 5

    private var normalizedSelected: Int {
        let s = selected / step
        let count = items.count
        return ((s % count) + count) % count
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Selection highlight box
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white)
                    .frame(height: itemHeight)
                    .shadow(color: Color.black.opacity(0.1), radius: 4)
                    .frame(maxWidth: .infinity)

                // Items
                VStack(spacing: 0) {
                    ForEach(-2...2, id: \.self) { offset in
                        let idx = ((normalizedSelected + offset) % items.count + items.count) % items.count
                        let isCenter = offset == 0

                        Text(items[idx])
                            .font(.system(size: isCenter ? 26 : 18, weight: isCenter ? .bold : .regular))
                            .foregroundStyle(isCenter ? Color.tfPrimaryContainer : Color.gray.opacity(0.5))
                            .frame(height: itemHeight)
                            .animation(.spring(response: 0.25), value: isCenter)
                    }
                }
                .offset(y: dragOffset)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            dragOffset = value.translation.height
                        }
                        .onEnded { value in
                            let steps = Int(round(-value.translation.height / itemHeight))
                            let newSelected = (selected + steps * step)
                            let count = items.count * step
                            selected = ((newSelected % count) + count) % count
                            withAnimation(.spring(response: 0.3)) {
                                dragOffset = 0
                            }
                        }
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
    }
}
