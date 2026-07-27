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
        .modelContainer(for: [Task.self, SpendingTransaction.self, CustomCategoryRecord.self])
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
    @EnvironmentObject var localization: LocalizationManager

    init(modelContext: ModelContext) {
        _viewModel = StateObject(wrappedValue: TaskViewModel(modelContext: modelContext))
        _spendingViewModel = StateObject(
            wrappedValue: SpendingViewModel(repository: SDSpendingRepository(context: modelContext))
        )
    }

    var body: some View {
        ContentView(viewModel: viewModel)
            .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
            .environmentObject(viewModel)
            .environmentObject(spendingViewModel)
    }
}
