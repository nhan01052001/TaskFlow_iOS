import SwiftUI

struct TaskDetailView: View {
    let task: Task
    let viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @EnvironmentObject var categoryManager: CategoryManager
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var showEdit = false

    private var strings: AppStrings { localization.strings }

    private var statusLabel: String {
        task.isCompleted ? strings.statusCompleted : strings.statusInProgress
    }
    private var statusColor: Color {
        task.isCompleted ? Color.tfSuccess : Color.tfPrimaryContainer
    }
    private var statusIcon: String {
        task.isCompleted ? "checkmark.circle.fill" : "bolt.fill"
    }

    private var dueDateLabel: String {
        if task.dueDate.isSameDay(as: Date()) { return strings.today }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date().startOfDay)!
        if task.dueDate.isSameDay(as: tomorrow) { return strings.tomorrow }
        return task.dueDate.formatted(as: "dd/MM/yyyy")
    }

    private var timeLabel: String {
        guard !task.timeStr.isEmpty else { return dueDateLabel }
        return "\(task.timeStr) - \(dueDateLabel)"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // Status badge
                    HStack(spacing: 6) {
                        Image(systemName: statusIcon)
                            .font(.system(size: 11, weight: .semibold))
                        Text(statusLabel)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.12))
                    .foregroundStyle(statusColor)
                    .clipShape(Capsule())

                    // Title
                    Text(task.title)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                        .strikethrough(task.isCompleted, color: Color.tfOutline)

                    // Info cards
                    VStack(spacing: 10) {
                        // Category
                        DetailInfoCard {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(categoryManager.color(for: task.category).opacity(0.12))
                                        .frame(width: 36, height: 36)
                                    Image(systemName: categoryManager.icon(for: task.category))
                                        .font(.system(size: 16))
                                        .foregroundStyle(categoryManager.color(for: task.category))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(strings.labelCategory)
                                        .font(.caption)
                                        .foregroundStyle(Color.tfOutline)
                                    Text(strings.localizedCategory(task.category))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                                }
                                Spacer()
                            }
                        }

                        // Priority
                        DetailInfoCard {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(AppTheme.priorityColor(task.priority).opacity(0.12))
                                        .frame(width: 36, height: 36)
                                    Image(systemName: "exclamationmark")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(AppTheme.priorityColor(task.priority))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(strings.labelPriority)
                                        .font(.caption)
                                        .foregroundStyle(Color.tfOutline)
                                    Text(strings.localizedPriority(task.priority))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(AppTheme.priorityColor(task.priority))
                                }
                                Spacer()
                            }
                        }

                        // Time
                        DetailInfoCard {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.tfTertiary.opacity(0.12))
                                        .frame(width: 36, height: 36)
                                    Image(systemName: "clock.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(Color.tfTertiary)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(strings.labelTime)
                                        .font(.caption)
                                        .foregroundStyle(Color.tfOutline)
                                    Text(timeLabel)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                                    if task.isCompleted, let ct = task.completedTimeStr {
                                        Text(strings.completedAt(ct))
                                            .font(.caption)
                                            .foregroundStyle(Color.tfSuccess)
                                    }
                                }
                                Spacer()
                            }
                        }
                    }

                    // Notes
                    if !task.notes.isEmpty {
                        DetailInfoCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Image(systemName: "list.bullet.rectangle")
                                        .font(.system(size: 16))
                                        .foregroundStyle(Color.tfPrimaryContainer)
                                    Text(strings.labelNotes)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                                }
                                Text(task.notes)
                                    .font(.system(size: 14))
                                    .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.8) : Color.tfOnSurfaceVariant)
                                    .lineSpacing(5)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    Color.clear.frame(height: 40)
                }
                .padding(.horizontal)
                .padding(.top, 12)
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationTitle(strings.taskDetailTitle)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 14) {
                        Button {
                            viewModel.prepareEdit(task)
                            showEdit = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.tfPrimaryContainer)
                        }
                        Button {
                            viewModel.toggleCompletion(task)
                            dismiss()
                        } label: {
                            Image(systemName: task.isCompleted ? "arrow.uturn.left.circle" : "checkmark.circle")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(task.isCompleted ? Color.tfOutline : Color.tfSuccess)
                        }
                    }
                }
            }
            .sheet(isPresented: $showEdit) {
                AddTaskView(viewModel: viewModel, isPresented: $showEdit)
            }
        }
    }
}

// MARK: - Detail Info Card

struct DetailInfoCard<Content: View>: View {
    @Environment(\.colorScheme) var colorScheme
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.15 : 0.05), radius: 6, x: 0, y: 2)
    }
}
