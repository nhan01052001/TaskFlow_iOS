import SwiftUI
import SwiftData

@main
struct TaskFlowApp: App {
    @StateObject private var localization = LocalizationManager.shared
    @StateObject private var categoryManager = CategoryManager.shared

    var body: some Scene {
        WindowGroup {
            AppContainerView()
                .environmentObject(localization)
                .environmentObject(categoryManager)
        }
        .modelContainer(for: [Task.self, SpendingTransaction.self, CustomCategoryRecord.self, ChatMessage.self])
    }
}

struct AppContainerView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var categoryManager: CategoryManager

    var body: some View {
        AppRootView(modelContext: modelContext)
            .onAppear {
                let categoryRepo = SDCategoryRepository(context: modelContext)
                MigrationManager.migrateIfNeeded(context: modelContext)
                categoryManager.configure(repository: categoryRepo)
            }
    }
}

/// Holds the app's top-level ViewModels so `AppRootView` can construct them
/// exactly once, inside a single `@StateObject`'s autoclosure, instead of
/// hoisting construction into local `let`s that would otherwise run on every
/// `AppRootView` re-initialization (which happens whenever its parent
/// re-renders, not just once on first appearance).
@MainActor
final class AppViewModels: ObservableObject {
    let taskViewModel: TaskViewModel
    let spendingViewModel: SpendingViewModel
    let chatViewModel: ChatViewModel

    init(modelContext: ModelContext) {
        let taskVM = TaskViewModel(modelContext: modelContext)
        let spendingVM = SpendingViewModel(repository: SDSpendingRepository(context: modelContext))
        self.taskViewModel = taskVM
        self.spendingViewModel = spendingVM
        self.chatViewModel = ChatViewModel(
            repository: SDChatRepository(context: modelContext),
            taskViewModel: taskVM,
            spendingViewModel: spendingVM,
            localization: LocalizationManager.shared
        )
    }
}

struct AppRootView: View {
    @StateObject private var appViewModels: AppViewModels
    @EnvironmentObject var localization: LocalizationManager

    init(modelContext: ModelContext) {
        _appViewModels = StateObject(wrappedValue: AppViewModels(modelContext: modelContext))
    }

    var body: some View {
        ContentView(viewModel: appViewModels.taskViewModel)
            .preferredColorScheme(appViewModels.taskViewModel.isDarkMode ? .dark : .light)
            .environmentObject(appViewModels.taskViewModel)
            .environmentObject(appViewModels.spendingViewModel)
            .environmentObject(appViewModels.chatViewModel)
    }
}
