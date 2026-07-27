import SwiftUI

// MARK: - GlobalFAB
// Expandable FAB hiển thị 2 option: Tạo công việc + Tạo chi tiêu
// Đặt ở ContentView để dùng chung toàn app

struct GlobalFAB: View {
    @Binding var showAddTask: Bool
    @Binding var showAddSpending: Bool
    @ObservedObject var taskViewModel: TaskViewModel

    @State private var isExpanded = false
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // ── Dimmed overlay khi mở rộng ──
            if isExpanded {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                    .onTapGesture { collapse() }
                    .transition(.opacity)
            }

            VStack(alignment: .trailing, spacing: 12) {
                // ── Options (hiển thị khi expanded) ──
                if isExpanded {
                    FABOptionRow(
                        label: "Tạo công việc",
                        icon: "checkmark.circle.fill",
                        iconBg: Color.tfPrimaryContainer,
                        delay: 0.05
                    ) {
                        collapse()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            taskViewModel.resetForm()
                            showAddTask = true
                        }
                    }

                    FABOptionRow(
                        label: "Tạo chi tiêu",
                        icon: "banknote.fill",
                        iconBg: Color(hex: "#10B981"),
                        delay: 0.0
                    ) {
                        collapse()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            showAddSpending = true
                        }
                    }
                }

                // ── Main FAB button ──
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        isExpanded.toggle()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.tfPrimaryContainer)
                            .frame(width: 56, height: 56)
                            .shadow(color: Color.tfPrimaryContainer.opacity(0.45), radius: 10, x: 0, y: 5)

                        Image(systemName: isExpanded ? "xmark" : "plus")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .rotationEffect(.degrees(isExpanded ? 45 : 0))
                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isExpanded)
                    }
                }
            }
            .padding(.trailing, 20)
            .padding(.bottom, 90)
        }
        // ← KEY FIX: phải fill toàn màn để ZStack bottomTrailing có tác dụng
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .allowsHitTesting(isExpanded ? true : true) // luôn nhận tap ở FAB
    }

    private func collapse() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isExpanded = false
        }
    }
}

// MARK: - FAB Option Row

struct FABOptionRow: View {
    let label: String
    let icon: String
    let iconBg: Color
    let delay: Double
    let action: () -> Void

    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(label)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)

                ZStack {
                    Circle()
                        .fill(iconBg)
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundStyle(.white)
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, 6)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
            )
        }
        .buttonStyle(.plain)
        .transition(
            .asymmetric(
                insertion: .move(edge: .bottom).combined(with: .opacity),
                removal: .move(edge: .bottom).combined(with: .opacity)
            )
        )
    }
}
