import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: TaskViewModel
    @Binding var showAddTask: Bool
    @Binding var showNotifications: Bool
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    private var badge: String {
        let pct = viewModel.totalCount == 0 ? 0.0 : Double(viewModel.completedCount) / Double(viewModel.totalCount)
        if pct >= 1.0 { return strings.badgePerfect }
        if pct >= 0.6 { return strings.badgeAlmost }
        if pct > 0 { return strings.badgeKeepGoing }
        return strings.badgeStart
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Chào buổi sáng" }
        if hour < 18 { return "Chào buổi chiều" }
        return "Chào buổi tối"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    HomeHeader(
                        viewModel: viewModel,
                        showNotifications: $showNotifications
                    )
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // Greeting
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(greeting), \(viewModel.userName)!")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                        if !viewModel.userQuote.isEmpty {
                            Text(viewModel.userQuote)
                                .font(.system(size: 13))
                                .italic()
                                .foregroundStyle(Color.tfOutline)
                                .lineLimit(2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                    // Progress card
                    CircularProgressView(
                        progress: viewModel.totalCount == 0 ? 0 : Double(viewModel.completedCount) / Double(viewModel.totalCount),
                        done: viewModel.completedCount,
                        total: viewModel.totalCount,
                        badge: badge
                    )
                    .padding(.horizontal)

                    // Categories
                    CategoriesSectionView(viewModel: viewModel, strings: strings)
                        .padding(.horizontal)

                    // Today's tasks
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Hôm nay")
                                .font(.system(size: 16, weight: .semibold))
                                .padding(.horizontal)
                            Spacer()
                            if !viewModel.todayTasks.isEmpty {
                                Text("\(viewModel.todayTasks.count) công việc")
                                    .font(.caption)
                                    .foregroundStyle(Color.tfOutline)
                                    .padding(.horizontal)
                            }
                        }

                        if viewModel.todayTasks.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "checklist")
                                    .font(.system(size: 48))
                                    .foregroundStyle(Color.tfOutline.opacity(0.4))
                                Text(strings.noTasks)
                                    .foregroundStyle(Color.tfOutline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                        } else {
                            ForEach(viewModel.todayTasks) { task in
                                TaskItemCard(task: task, onToggle: {
                                    viewModel.toggleCompletion(task)
                                }, onDelete: {
                                    viewModel.deleteTask(task)
                                }, viewModel: viewModel)
                                .padding(.horizontal)
                            }
                        }
                    }

                    // Upcoming tasks
                    if !viewModel.upcomingTasks.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(strings.upcomingTasks)
                                .font(.system(size: 16, weight: .semibold))
                                .padding(.horizontal)

                            ForEach(viewModel.upcomingTasks) { task in
                                UpcomingTaskCard(task: task)
                                    .padding(.horizontal)
                            }
                        }
                    }

                    Color.clear.frame(height: 80)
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
        }
    }
}

struct HomeHeader: View {
    @ObservedObject var viewModel: TaskViewModel
    @Binding var showNotifications: Bool
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack {
            // Avatar
            Group {
                if viewModel.userAvatarUrl.hasPrefix("/"),
                   let uiImage = UIImage(contentsOfFile: viewModel.userAvatarUrl) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else if !viewModel.userAvatarUrl.isEmpty,
                          let url = URL(string: viewModel.userAvatarUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        avatarFallback
                    }
                } else {
                    avatarFallback
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())

            Text("TaskFlow")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.tfPrimaryContainer)

            Spacer()

            Button {
                showNotifications = true
            } label: {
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

struct CategoriesSectionView: View {
    @ObservedObject var viewModel: TaskViewModel
    let strings: AppStrings
    @Environment(\.colorScheme) var colorScheme

    private let categories = ["Công việc", "Cá nhân", "Học tập"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(strings.categoriesTitle)
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Text(strings.seeAll)
                    .font(.subheadline)
                    .foregroundStyle(Color.tfPrimaryContainer)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(categories, id: \.self) { cat in
                        let count = viewModel.allTasks.filter { $0.category == cat }.count
                        CategoryCard(category: cat, count: count, colorScheme: colorScheme)
                    }
                }
            }
        }
    }
}

struct CategoryCard: View {
    let category: String
    let count: Int
    let colorScheme: ColorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                Circle()
                    .fill(AppTheme.categoryLightColor(category))
                    .frame(width: 40, height: 40)
                Image(systemName: AppTheme.categoryIcon(category))
                    .font(.system(size: 16))
                    .foregroundStyle(AppTheme.categoryColor(category))
            }
            Text(category)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Text("\(count) công việc")
                .font(.caption)
                .foregroundStyle(Color.tfOutline)
        }
        .padding(14)
        .frame(width: 110)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 4, x: 0, y: 1)
    }
}

struct UpcomingTaskCard: View {
    let task: Task
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(AppTheme.categoryColor(task.category))
                .frame(width: 4)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.caption2)
                        Text(task.timeStr.isEmpty ? "Chưa đặt giờ" : task.timeStr)
                            .font(.caption)
                    }
                    .foregroundStyle(Color.tfOutline)
                }
                Spacer()
                Text(task.category)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.categoryLightColor(task.category))
                    .foregroundStyle(AppTheme.categoryColor(task.category))
                    .clipShape(Capsule())
            }
            .padding(12)
        }
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 1)
    }
}
