import SwiftUI

struct CategoryListView: View {
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @EnvironmentObject var categoryManager: CategoryManager
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var searchText = ""
    @State private var showAddCategory = false
    @State private var newCategoryName = ""
    @State private var deleteTarget: CategoryInfo? = nil

    private var strings: AppStrings { localization.strings }

    private var filtered: [CategoryInfo] {
        if searchText.isEmpty { return categoryManager.all }
        return categoryManager.all.filter {
            strings.localizedCategory($0.key).localizedCaseInsensitiveContains(searchText) ||
            $0.key.localizedCaseInsensitiveContains(searchText)
        }
    }

    private func taskCount(_ key: String) -> Int {
        viewModel.allTasks.filter { $0.category == key }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.tfOutline)
                    TextField(strings.searchCategory, text: $searchText)
                        .font(.system(size: 15))
                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.tfOutline)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.tfOutline.opacity(0.2), lineWidth: 1))
                .padding(.horizontal)
                .padding(.vertical, 12)

                // Grid
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(filtered) { cat in
                            NavigationLink {
                                CategoryDetailView(
                                    viewModel: viewModel,
                                    category: cat.key,
                                    categoryInfo: cat
                                )
                            } label: {
                                CategoryGridCard(
                                    info: cat,
                                    displayName: strings.localizedCategory(cat.key),
                                    count: taskCount(cat.key),
                                    strings: strings,
                                    colorScheme: colorScheme
                                )
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                if !cat.isBuiltIn {
                                    Button(role: .destructive) {
                                        deleteTarget = cat
                                    } label: {
                                        Label(strings.delete, systemImage: "trash")
                                    }
                                }
                            }
                        }

                        // Add new category card
                        if searchText.isEmpty {
                            AddCategoryCard(strings: strings, colorScheme: colorScheme) {
                                showAddCategory = true
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationTitle(strings.categoriesNavTitle)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddCategory = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }
                }
            }
            // Add category alert
            .alert(strings.addCategoryTitle, isPresented: $showAddCategory) {
                TextField(strings.addCategoryPlaceholder, text: $newCategoryName)
                Button(strings.confirm) {
                    categoryManager.addCategory(name: newCategoryName.trimmingCharacters(in: .whitespaces))
                    newCategoryName = ""
                }
                .disabled(newCategoryName.trimmingCharacters(in: .whitespaces).isEmpty)
                Button(strings.cancel, role: .cancel) { newCategoryName = "" }
            }
            // Delete custom category confirmation
            .alert(strings.deleteCategory, isPresented: Binding(
                get: { deleteTarget != nil },
                set: { if !$0 { deleteTarget = nil } }
            )) {
                Button(strings.delete, role: .destructive) {
                    if let target = deleteTarget {
                        categoryManager.deleteCategory(key: target.key)
                    }
                    deleteTarget = nil
                }
                Button(strings.cancel, role: .cancel) { deleteTarget = nil }
            } message: {
                if let target = deleteTarget {
                    Text(strings.deleteCategoryConfirm(target.key))
                }
            }
        }
    }
}

// MARK: - Add Category Card

struct AddCategoryCard: View {
    let strings: AppStrings
    let colorScheme: ColorScheme
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.tfPrimaryContainer.opacity(colorScheme == .dark ? 0.25 : 0.1))
                        .frame(width: 56, height: 56)
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(Color.tfPrimaryContainer)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(strings.addCategoryTitle)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.tfPrimaryContainer)
                    Text(strings.addCategorySubtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.tfPrimaryContainer.opacity(0.6))
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.tfPrimaryContainer.opacity(0.35), lineWidth: 2)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    )
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.04), radius: 8, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Category Grid Card

struct CategoryGridCard: View {
    let info: CategoryInfo
    let displayName: String
    let count: Int
    let strings: AppStrings
    let colorScheme: ColorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(colorScheme == .dark ? info.color.opacity(0.25) : info.lightColor)
                    .frame(width: 56, height: 56)
                Image(systemName: info.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(info.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    .lineLimit(1)
                Text(strings.tasksCountShort(count))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.tfOutline)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.06), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Category Detail

struct CategoryDetailView: View {
    @ObservedObject var viewModel: TaskViewModel
    let category: String   // canonical key
    let categoryInfo: CategoryInfo
    @EnvironmentObject var localization: LocalizationManager
    @EnvironmentObject var categoryManager: CategoryManager
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    private var tasks: [Task] {
        viewModel.allTasks.filter { $0.category == category }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private var completedCount: Int { tasks.filter { $0.isCompleted }.count }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Stats header card
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(colorScheme == .dark ? categoryInfo.color.opacity(0.25) : categoryInfo.lightColor)
                            .frame(width: 64, height: 64)
                        Image(systemName: categoryInfo.icon)
                            .font(.system(size: 28))
                            .foregroundStyle(categoryInfo.color)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(strings.localizedCategory(category))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                        HStack(spacing: 12) {
                            Label(strings.totalCountLabel(tasks.count), systemImage: "list.bullet")
                                .font(.caption)
                                .foregroundStyle(Color.tfOutline)
                            Label(strings.doneCountLabel(completedCount), systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(Color.tfSuccess)
                        }
                    }
                    Spacer()
                }
                .padding(16)
                .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
                .padding(.horizontal)

                // Task list
                if tasks.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 48))
                            .foregroundStyle(Color.tfOutline.opacity(0.3))
                        Text(strings.noTasksInCategory)
                            .foregroundStyle(Color.tfOutline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(tasks) { task in
                            TaskItemCard(task: task, onToggle: {
                                viewModel.toggleCompletion(task)
                            }, onDelete: {
                                viewModel.deleteTask(task)
                            }, viewModel: viewModel)
                            .padding(.horizontal)
                        }
                    }
                }

                Color.clear.frame(height: 40)
            }
            .padding(.top, 8)
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
        .navigationTitle(strings.localizedCategory(category))
        .navigationBarTitleDisplayMode(.inline)
    }
}
