import SwiftUI
import SwiftData

struct ContentView: View {
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @State private var showSplash = true
    @State private var selectedTab = 0
    @State private var showAddTask = false
    @State private var showNotifications = false

    var body: some View {
        Group {
            if showSplash {
                SplashView(isSetupComplete: viewModel.isSetupComplete) {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
            } else if !viewModel.isSetupComplete {
                ProfileSetupView(viewModel: viewModel) {
                    viewModel.isSetupComplete = true
                }
            } else {
                mainTabView
            }
        }
    }

    private var mainTabView: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView(
                    viewModel: viewModel,
                    showAddTask: $showAddTask,
                    showNotifications: $showNotifications
                )
                .tag(0)

                TasksView(
                    viewModel: viewModel,
                    showAddTask: $showAddTask,
                    showNotifications: $showNotifications
                )
                .tag(1)

                CalendarView(
                    viewModel: viewModel,
                    showAddTask: $showAddTask,
                    showNotifications: $showNotifications
                )
                .tag(2)

                ProfileView(
                    viewModel: viewModel,
                    showNotifications: $showNotifications
                )
                .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            CustomBottomNav(selectedTab: $selectedTab, viewModel: viewModel)
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $showAddTask, onDismiss: { viewModel.resetForm() }) {
            AddTaskView(viewModel: viewModel, isPresented: $showAddTask)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationView(viewModel: viewModel)
        }
        .onOpenURL { url in
            if url.scheme == "taskflow", url.host == "addtask" {
                viewModel.resetForm()
                showAddTask = true
            }
        }
    }
}
