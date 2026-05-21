import SwiftUI

struct TasksView: View {
    @ObservedObject var viewModel: TaskViewModel
    @Binding var showAddTask: Bool
    @Binding var showNotifications: Bool
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    @State private var showFilterSheet = false
    @State private var sortOption = "Mới nhất"
    @State private var categoryFilter = "Tất cả"
    @State private var pendingSortOption = "Mới nhất"
    @State private var pendingCategoryFilter = "Tất cả"

    private var strings: AppStrings { localization.strings }

    private var statusTabs: [String] {
        [strings.filterAll, strings.filterInProgress, strings.filterDone]
    }

    private var displayedTasks: [Task] {
        var tasks = viewModel.filteredTasks

        if categoryFilter != "Tất cả" && categoryFilter != "All" {
            tasks = tasks.filter { $0.category == categoryFilter }
        }

        switch sortOption {
        case "Cũ nhất", "Oldest":
            tasks = tasks.sorted { $0.createdAt < $1.createdAt }
        case "Ưu tiên", "Priority":
            tasks = tasks.sorted { $0.priorityOrder < $1.priorityOrder }
        default:
            tasks = tasks.sorted { $0.createdAt > $1.createdAt }
        }

        return tasks
    }

    private var isFilterActive: Bool {
        sortOption != "Mới nhất" || categoryFilter != "Tất cả"
    }

    private var pendingTodayCount: Int {
        viewModel.todayTasks.filter { !$0.isCompleted }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                HStack(spacing: 10) {
                    avatarView
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())

                    Text("TaskFlow")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.tfPrimaryContainer)

                    Spacer()

                    Button { showNotifications = true } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.tfPrimaryContainer)
                            Circle()
                                .fill(Color.tfError)
                                .frame(width: 8, height: 8)
                                .offset(x: 2, y: -2)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 12)

                // Page title
                Text("Danh sách công việc")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.bottom, 12)

                // Search + Filter button
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Color.tfOutline)
                            .font(.system(size: 16))
                        TextField(strings.searchPlaceholder, text: $viewModel.searchQuery)
                            .font(.system(size: 15))
                        if !viewModel.searchQuery.isEmpty {
                            Button { viewModel.searchQuery = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Color.tfOutline)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.tfOutline.opacity(0.2), lineWidth: 1)
                    )

                    Button { showFilterSheet = true } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "line.3.horizontal.decrease")
                                .font(.system(size: 18))
                                .foregroundStyle(isFilterActive ? Color.tfPrimaryContainer : Color.tfOnSurface.opacity(0.6))
                                .frame(width: 46, height: 46)
                                .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.tfSurfaceVariant.opacity(0.6))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            if isFilterActive {
                                Circle()
                                    .fill(Color.tfError)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 2, y: -2)
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 12)

                // Status filter tabs
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(statusTabs, id: \.self) { tab in
                            Button {
                                viewModel.selectedFilterStatus = tab
                            } label: {
                                Text(tab)
                                    .font(.system(size: 14, weight: .semibold))
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 9)
                                    .background(
                                        viewModel.selectedFilterStatus == tab
                                            ? Color.tfPrimaryContainer
                                            : (colorScheme == .dark ? Color.tfSurfaceDark : Color.tfSurfaceVariant.opacity(0.6))
                                    )
                                    .foregroundStyle(
                                        viewModel.selectedFilterStatus == tab ? .white : Color.tfOutline
                                    )
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 12)

                // Task list or empty state
                if displayedTasks.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "checklist")
                            .font(.system(size: 56))
                            .foregroundStyle(Color.tfOutline.opacity(0.3))
                        Text(strings.noTasks)
                            .font(.system(size: 15))
                            .foregroundStyle(Color.tfOutline)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(displayedTasks) { task in
                                TasksListCard(task: task, onToggle: {
                                    viewModel.toggleCompletion(task)
                                }, onDelete: {
                                    viewModel.deleteTask(task)
                                })
                                .padding(.horizontal)
                            }

                            // Footer
                            if pendingTodayCount > 0 {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Color.tfOutline)
                                    Text("Bạn còn \(pendingTodayCount) công việc cần làm hôm nay")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.tfOutline)
                                }
                                .padding(.vertical, 16)
                            } else if !displayedTasks.isEmpty {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Color.tfSuccess)
                                    Text("Bạn đã hoàn thành tất cả công việc hôm nay 🎉")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.tfOutline)
                                }
                                .padding(.vertical, 16)
                            }

                            Color.clear.frame(height: 80)
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationBarHidden(true)
            .overlay(alignment: .bottomTrailing) {
                Button {
                    viewModel.resetForm()
                    showAddTask = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.tfPrimaryContainer)
                        .clipShape(Circle())
                        .shadow(color: Color.tfPrimaryContainer.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 90)
            }
            .sheet(isPresented: $showFilterSheet) {
                FilterSheetView(
                    sortOption: $pendingSortOption,
                    categoryFilter: $pendingCategoryFilter,
                    strings: strings,
                    onApply: {
                        sortOption = pendingSortOption
                        categoryFilter = pendingCategoryFilter
                        showFilterSheet = false
                    },
                    onReset: {
                        pendingSortOption = "Mới nhất"
                        pendingCategoryFilter = "Tất cả"
                        sortOption = "Mới nhất"
                        categoryFilter = "Tất cả"
                    }
                )
                .presentationDetents([.medium])
            }
        }
    }

    @ViewBuilder
    private var avatarView: some View {
        if viewModel.userAvatarUrl.hasPrefix("/"),
           let uiImage = UIImage(contentsOfFile: viewModel.userAvatarUrl) {
            Image(uiImage: uiImage).resizable().scaledToFill()
        } else if !viewModel.userAvatarUrl.isEmpty,
                  let url = URL(string: viewModel.userAvatarUrl) {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: { avatarFallback }
        } else {
            avatarFallback
        }
    }

    private var avatarFallback: some View {
        Circle()
            .fill(Color.tfPrimaryContainer.opacity(0.15))
            .overlay(
                Text(viewModel.userName.isEmpty ? "T" : String(viewModel.userName.prefix(1).uppercased()))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.tfPrimaryContainer)
            )
    }
}

// MARK: - Tasks List Card

struct TasksListCard: View {
    let task: Task
    let onToggle: () -> Void
    let onDelete: () -> Void
    @Environment(\.colorScheme) var colorScheme

    private var chipBg: Color {
        switch task.category {
        case "Công việc": return Color.tfPrimaryContainer.opacity(0.12)
        case "Cá nhân":   return Color.tfTertiary.opacity(0.12)
        case "Học tập":   return Color.tfSecondary.opacity(0.12)
        default:          return Color.tfOutline.opacity(0.1)
        }
    }

    private var chipFg: Color {
        switch task.category {
        case "Công việc": return Color.tfPrimaryContainer
        case "Cá nhân":   return Color.tfTertiary
        case "Học tập":   return Color.tfSecondary
        default:          return Color.tfOutline
        }
    }

    private var timeLabel: String {
        if task.isCompleted, let t = task.completedTimeStr { return t }
        let dateStr = task.dueDate.isSameDay(as: Date())
            ? "Hôm nay"
            : task.dueDate.formatted(as: "dd/MM")
        return task.timeStr.isEmpty ? dateStr : "\(task.timeStr) - \(dateStr)"
    }

    var body: some View {
        SwipeableTaskRow(onDelete: onDelete) {
            HStack(alignment: .top, spacing: 12) {
                // Square checkbox
                Button(action: onToggle) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(task.isCompleted ? Color.tfSuccess : Color.clear)
                            .frame(width: 22, height: 22)
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(
                                task.isCompleted ? Color.tfSuccess : Color.tfOutline.opacity(0.45),
                                lineWidth: 1.8
                            )
                            .frame(width: 22, height: 22)
                        if task.isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .buttonStyle(.plain)
                .padding(.top, 2)

                // Title + meta
                VStack(alignment: .leading, spacing: 5) {
                    Text(task.title)
                        .font(.system(size: 16, weight: .semibold))
                        .strikethrough(task.isCompleted, color: Color.tfOutline)
                        .foregroundStyle(
                            task.isCompleted
                                ? Color.tfOutline
                                : (colorScheme == .dark ? .white : Color.tfOnSurface)
                        )
                        .lineLimit(2)

                    HStack(spacing: 4) {
                        Image(systemName: task.isCompleted ? "calendar.badge.checkmark" : "clock")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.tfOutline)
                        Text(timeLabel)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.tfOutline)
                    }
                }

                Spacer(minLength: 4)

                // Category chip
                Text(task.category)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(chipBg)
                    .foregroundStyle(chipFg)
                    .clipShape(Capsule())
            }
            .padding(14)
            .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.tfOutline.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.04), radius: 6, x: 0, y: 2)
            .opacity(task.isCompleted ? 0.7 : 1.0)
        }
    }
}

// MARK: - Filter Sheet (unchanged)

struct FilterSheetView: View {
    @Binding var sortOption: String
    @Binding var categoryFilter: String
    let strings: AppStrings
    let onApply: () -> Void
    let onReset: () -> Void
    @Environment(\.colorScheme) var colorScheme

    private let sortOptions = ["Mới nhất", "Cũ nhất", "Ưu tiên"]
    private let categories = ["Tất cả", "Công việc", "Cá nhân", "Học tập", "Khác"]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Capsule()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 36, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)

            Text(strings.filterTitle)
                .font(.system(size: 18, weight: .bold))
                .padding(.horizontal)

            VStack(alignment: .leading, spacing: 10) {
                Text(strings.sortBy)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.tfOutline)
                    .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(sortOptions, id: \.self) { opt in
                            Button {
                                sortOption = opt
                            } label: {
                                Text(opt)
                                    .font(.system(size: 14))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(sortOption == opt ? Color.tfPrimaryContainer : (colorScheme == .dark ? Color.tfSurfaceDark : Color.tfSurfaceVariant))
                                    .foregroundStyle(sortOption == opt ? .white : Color.tfOnSurface)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(strings.filterCategory)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.tfOutline)
                    .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { cat in
                            Button {
                                categoryFilter = cat
                            } label: {
                                Text(cat)
                                    .font(.system(size: 14))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(categoryFilter == cat ? Color.tfPrimaryContainer : (colorScheme == .dark ? Color.tfSurfaceDark : Color.tfSurfaceVariant))
                                    .foregroundStyle(categoryFilter == cat ? .white : Color.tfOnSurface)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }

            Spacer()

            HStack(spacing: 12) {
                Button(strings.resetFilter) { onReset() }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.tfSurfaceVariant)
                    .foregroundStyle(Color.tfOnSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())

                Button(strings.applyFilter) { onApply() }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.tfPrimaryContainer)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
            }
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.white)
    }
}
