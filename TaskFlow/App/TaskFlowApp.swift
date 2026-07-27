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

struct AppRootView: View {
    @StateObject private var viewModel: TaskViewModel
    @StateObject private var spendingViewModel: SpendingViewModel
    @StateObject private var chatViewModel: ChatViewModel
    @EnvironmentObject var localization: LocalizationManager

    init(modelContext: ModelContext) {
        let taskVM = TaskViewModel(modelContext: modelContext)
        let spendingVM = SpendingViewModel(repository: SDSpendingRepository(context: modelContext))
        _viewModel = StateObject(wrappedValue: taskVM)
        _spendingViewModel = StateObject(wrappedValue: spendingVM)
        _chatViewModel = StateObject(wrappedValue: ChatViewModel(
            repository: SDChatRepository(context: modelContext),
            taskViewModel: taskVM,
            spendingViewModel: spendingVM,
            localization: LocalizationManager.shared
        ))
    }

    var body: some View {
        ContentView(viewModel: viewModel)
            .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
            .environmentObject(viewModel)
            .environmentObject(spendingViewModel)
            .environmentObject(chatViewModel)
    }
}
