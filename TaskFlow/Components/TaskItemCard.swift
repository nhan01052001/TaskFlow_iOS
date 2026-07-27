import SwiftUI

struct TaskItemCard: View {
    let task: Task
    let onToggle: () -> Void
    let onDelete: () -> Void
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @EnvironmentObject var categoryManager: CategoryManager
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    var body: some View {
        SwipeableTaskRow(onDelete: onDelete) {
            HStack(spacing: 0) {
                // Priority stripe
                Rectangle()
                    .fill(AppTheme.priorityColor(task.priority))
                    .frame(width: 4)
                    .clipShape(RoundedRectangle(cornerRadius: 2))

                HStack(spacing: 12) {
                    // Checkbox
                    Button(action: onToggle) {
                        ZStack {
                            Circle()
                                .strokeBorder(task.isCompleted ? Color.tfPrimaryContainer : Color.tfOutline, lineWidth: 1.5)
                                .frame(width: 24, height: 24)
                            if task.isCompleted {
                                Circle()
                                    .fill(Color.tfPrimaryContainer)
                                    .frame(width: 24, height: 24)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(task.title)
                            .font(.system(size: 15, weight: .medium))
                            .strikethrough(task.isCompleted)
                            .foregroundStyle(task.isCompleted ? Color.tfOutline : (colorScheme == .dark ? .white : Color.tfOnSurface))
                            .lineLimit(2)

                        HStack(spacing: 8) {
                            // Category badge
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(categoryManager.color(for: task.category))
                                    .frame(width: 6, height: 6)
                                Text(strings.localizedCategory(task.category))
                                    .font(.caption)
                                    .foregroundStyle(categoryManager.color(for: task.category))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(categoryManager.lightColor(for: task.category))
                            .clipShape(Capsule())

                            if !task.timeStr.isEmpty {
                                HStack(spacing: 3) {
                                    Image(systemName: "clock")
                                        .font(.caption2)
                                    Text(task.timeStr)
                                        .font(.caption)
                                }
                                .foregroundStyle(Color.tfOutline)
                            }
                        }
                    }

                    Spacer()

                    // Priority indicator
                    Circle()
                        .fill(AppTheme.priorityColor(task.priority))
                        .frame(width: 8, height: 8)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
            }
            .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 4, x: 0, y: 1)
        }
    }
}
