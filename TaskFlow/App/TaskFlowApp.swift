import SwiftUI
import SwiftData

@main
struct TaskFlowApp: App {
    @StateObject private var localization = LocalizationManager.shared

    var body: some Scene {
        WindowGroup {
            AppContainerView()
                .environmentObject(localization)
        }
        .modelContainer(for: Task.self)
    }
}

// Bridges the SwiftData environment into the ViewModel
struct AppContainerView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        AppRootView(modelContext: modelContext)
    }
}

struct AppRootView: View {
    @StateObject private var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager

    init(modelContext: ModelContext) {
        _viewModel = StateObject(wrappedValue: TaskViewModel(modelContext: modelContext))
    }

    var body: some View {
        ContentView(viewModel: viewModel)
            .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
            .environmentObject(viewModel)
    }
}
