import SwiftUI

struct NotificationView: View {
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    private var todayItems: [Task] {
        viewModel.allTasks
            .filter { $0.dueDate.isSameDay(as: Date()) }
            .sorted { !$0.isCompleted && $1.isCompleted }
    }

    private var olderItems: [Task] {
        let today = Date().startOfDay
        return viewModel.allTasks
            .filter { !$0.dueDate.isSameDay(as: Date()) && $0.dueDate < today }
            .sorted { $0.dueDate > $1.dueDate }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if viewModel.allTasks.isEmpty {
                        emptyState
                    } else {
                        if !todayItems.isEmpty {
                            notiSection(title: "Hôm nay", items: todayItems)
                        }
                        if !olderItems.isEmpty {
                            notiSection(title: "Trước đó", items: olderItems)
                        }
                        if todayItems.isEmpty && olderItems.isEmpty {
                            upcomingState
                        }
                    }
                    Color.clear.frame(height: 20)
                }
                .padding(.top, 8)
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationTitle(strings.notificationsTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(Color.tfOutline)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func notiSection(title: String, items: [Task]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 2)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, task in
                    NotiItemRow(task: task, colorScheme: colorScheme)
                    if index < items.count - 1 {
                        Divider()
                            .padding(.leading, 74)
                    }
                }
            }
            .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 6, x: 0, y: 2)
            .padding(.horizontal)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.tfOutline.opacity(0.1))
                    .frame(width: 80, height: 80)
                Image(systemName: "bell.slash")
                    .font(.system(size: 32))
                    .foregroundStyle(Color.tfOutline.opacity(0.5))
            }
            Text(strings.notificationsEmpty)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Text(strings.notificationsEmptySub)
                .font(.subheadline)
                .foregroundStyle(Color.tfOutline)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
    }

    private var upcomingState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.tfPrimaryContainer.opacity(0.1))
                    .frame(width: 80, height: 80)
                Image(systemName: "bell")
                    .font(.system(size: 32))
                    .foregroundStyle(Color.tfPrimaryContainer.opacity(0.5))
            }
            Text("Chưa có thông báo")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Text("Các nhắc nhở công việc sẽ hiển thị ở đây")
                .font(.subheadline)
                .foregroundStyle(Color.tfOutline)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Notification Item Row

private struct NotiItemRow: View {
    let task: Task
    let colorScheme: ColorScheme

    private var isOverdue: Bool {
        !task.isCompleted && task.dueDate < Date().startOfDay
    }

    private var iconBg: Color {
        if task.isCompleted { return Color.tfSuccess.opacity(0.14) }
        if isOverdue { return Color.tfError.opacity(0.12) }
        return Color.tfPrimaryContainer.opacity(0.12)
    }

    private var iconFg: Color {
        if task.isCompleted { return Color.tfSuccess }
        if isOverdue { return Color.tfError }
        return Color.tfPrimaryContainer
    }

    private var iconName: String {
        if task.isCompleted { return "checkmark.circle.fill" }
        if isOverdue { return "exclamationmark.circle.fill" }
        return "alarm.fill"
    }

    private var notiTitle: String {
        if task.isCompleted { return "Hoàn thành nhiệm vụ" }
        if isOverdue { return "Quá hạn" }
        return "Nhắc nhở công việc"
    }

    private var notiDesc: String {
        if task.isCompleted {
            return "Bạn đã hoàn thành công việc \"\(task.title)\". Tuyệt vời!"
        }
        if isOverdue {
            let days = Calendar.current.dateComponents([.day], from: task.dueDate, to: Date()).day ?? 0
            return "Công việc \"\(task.title)\" đã quá hạn \(days) ngày."
        }
        let timeHint = task.timeStr.isEmpty ? "chưa đặt giờ" : task.timeStr
        return "\"\(task.title)\" sẽ bắt đầu lúc \(timeHint). Vui lòng chuẩn bị."
    }

    private var timeLabel: String {
        if task.isCompleted {
            return task.completedTimeStr.flatMap {
                $0.components(separatedBy: " ").last
            } ?? ""
        }
        if isOverdue {
            let days = Calendar.current.dateComponents([.day], from: task.dueDate, to: Date()).day ?? 0
            return "\(days) ngày"
        }
        return task.timeStr.isEmpty ? "Hôm nay" : task.timeStr
    }

    private var showDot: Bool {
        !task.isCompleted && task.priority == "Cao"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(iconBg)
                    .frame(width: 46, height: 46)
                Image(systemName: iconName)
                    .font(.system(size: 20))
                    .foregroundStyle(iconFg)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 6) {
                    Text(notiTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    Spacer()
                    Text(timeLabel)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.tfOutline)
                    if showDot {
                        Circle()
                            .fill(Color.tfPrimaryContainer)
                            .frame(width: 8, height: 8)
                    }
                }

                Text(notiDesc)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.tfOutline)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
    }
}
