import SwiftUI
import SwiftData

struct ContentView: View {
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @State private var showSplash = true
    @State private var selectedTab = 0
    @State private var showAddTask = false
    @State private var showNotifications = false
    @State private var showAddSpending = false
    @EnvironmentObject var spendingViewModel: SpendingViewModel
    @EnvironmentObject var chatViewModel: ChatViewModel
    @State private var showChat = false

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
                // Tab 0: Trang chủ
                HomeView(
                    viewModel: viewModel,
                    showAddTask: $showAddTask,
                    showNotifications: $showNotifications
                )
                .tag(0)

                // Tab 1: Chi tiêu
                SpendingView(viewModel: spendingViewModel)
                    .tag(1)

                // Tab 2: Công việc
                TasksView(
                    viewModel: viewModel,
                    showAddTask: $showAddTask,
                    showNotifications: $showNotifications
                )
                .tag(2)

                // Tab 3: Lịch
                CalendarView(
                    viewModel: viewModel,
                    showAddTask: $showAddTask,
                    showNotifications: $showNotifications
                )
                .tag(3)

                // Tab 4: Hồ sơ
                ProfileView(
                    viewModel: viewModel,
                    showNotifications: $showNotifications
                )
                .tag(4)
            }
            .tabViewStyle(.automatic)
            .toolbar(.hidden, for: .tabBar)

            CustomBottomNav(selectedTab: $selectedTab, viewModel: viewModel)

            // ── Global FAB (expandable, dùng chung toàn app) ──
            GlobalFAB(
                showAddTask: $showAddTask,
                showAddSpending: $showAddSpending,
                taskViewModel: viewModel
            )

            ChatBubbleView(showChat: $showChat)
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $showAddTask, onDismiss: { viewModel.resetForm() }) {
            AddTaskView(viewModel: viewModel, isPresented: $showAddTask)
        }
        .sheet(isPresented: $showAddSpending) {
            AddSpendingView(viewModel: spendingViewModel, isPresented: $showAddSpending)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationView(viewModel: viewModel)
        }
        .fullScreenCover(isPresented: $showChat) {
            ChatView(viewModel: chatViewModel)
        }
        .onOpenURL { url in
            if url.scheme == "taskflow", url.host == "addtask" {
                viewModel.resetForm()
                showAddTask = true
            }
        }
    }
}
