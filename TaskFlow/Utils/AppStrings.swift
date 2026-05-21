import Foundation

struct AppStrings: Sendable {
    // App
    let appName: String
    let appSubtitle: String

    // Navigation
    let navHome: String
    let navTasks: String
    let navCalendar: String
    let navProfile: String

    // Home
    let greeting: @Sendable (String) -> String
    let progressCard: String
    let tasksToday: String
    let tasksCompleted: String
    let categoriesTitle: String
    let seeAll: String
    let importantTasks: String
    let upcomingTasks: String
    let noTasks: String
    let badgePerfect: String
    let badgeAlmost: String
    let badgeKeepGoing: String
    let badgeStart: String

    // Tasks
    let searchPlaceholder: String
    let filterTitle: String
    let sortBy: String
    let sortNewest: String
    let sortOldest: String
    let sortPriority: String
    let filterCategory: String
    let filterAll: String
    let filterInProgress: String
    let filterDone: String
    let applyFilter: String
    let resetFilter: String
    let tasksTotal: @Sendable (Int) -> String

    // Add Task
    let addTask: String
    let editTask: String
    let taskTitle: String
    let taskTitlePlaceholder: String
    let taskCategory: String
    let taskPriority: String
    let taskDate: String
    let taskTime: String
    let taskNotes: String
    let taskNotesPlaceholder: String
    let save: String
    let cancel: String
    let quote: String

    // Calendar
    let calendarTitle: String
    let tasksOnDate: @Sendable (Int, Int, Int) -> String

    // Profile
    let profileTitle: String
    let profileName: String
    let profileEmail: String
    let profileGoal: String
    let profileGoalLabel: @Sendable (Int) -> String
    let statsTotal: String
    let statsCompleted: String
    let statsRate: String
    let settingsTitle: String
    let darkMode: String
    let reminder: String
    let reminderMinutes: @Sendable (Int) -> String
    let language: String
    let exportTasks: String
    let importTasks: String
    let deleteAll: String
    let deleteAllConfirm: String
    let changeQuote: String
    let quoteHint: String
    let version: String
    let getStarted: String

    // Profile Setup
    let setupTitle: String
    let setupSubtitle: String
    let yourName: String
    let namePlaceholder: String
    let emailPhone: String
    let emailPhonePlaceholder: String
    let dailyGoal: String
    let custom: String
    let customGoalTitle: String
    let customGoalHint: String

    // Notifications
    let notificationsTitle: String
    let notificationsEmpty: String
    let notificationsEmptySub: String
    let notificationsUpcoming: String
    let notificationsCompleted: String
    let notificationTaskDesc: @Sendable (String, String, String) -> String
    let notificationCompletedDesc: @Sendable (String) -> String

    // Categories
    let catWork: String
    let catPersonal: String
    let catStudy: String
    let catOther: String

    // Priorities
    let priLow: String
    let priMedium: String
    let priHigh: String

    // Weekdays
    let weekdays: [String]
    let months: [String]

    // Misc
    let today: String
    let tomorrow: String
    let noTime: String
    let delete: String
    let confirm: String
}

nonisolated(unsafe) let viStrings = AppStrings(
    appName: "TaskFlow",
    appSubtitle: "Quản lý công việc thông minh",
    navHome: "Trang chủ",
    navTasks: "Công việc",
    navCalendar: "Lịch",
    navProfile: "Hồ sơ",
    greeting: { "Xin chào, \($0)!" },
    progressCard: "Tiến độ hôm nay",
    tasksToday: "Công việc hôm nay",
    tasksCompleted: "Đã hoàn thành",
    categoriesTitle: "Danh mục",
    seeAll: "Xem tất cả",
    importantTasks: "Công việc quan trọng",
    upcomingTasks: "Sắp diễn ra",
    noTasks: "Chưa có công việc nào",
    badgePerfect: "Tuyệt vời! 🎉",
    badgeAlmost: "Sắp xong! 🚀",
    badgeKeepGoing: "Cố gắng lên! 💪",
    badgeStart: "Bắt đầu thôi! ✨",
    searchPlaceholder: "Tìm kiếm công việc...",
    filterTitle: "Lọc & Sắp xếp",
    sortBy: "Sắp xếp theo",
    sortNewest: "Mới nhất",
    sortOldest: "Cũ nhất",
    sortPriority: "Ưu tiên",
    filterCategory: "Danh mục",
    filterAll: "Tất cả",
    filterInProgress: "Đang làm",
    filterDone: "Đã xong",
    applyFilter: "Áp dụng",
    resetFilter: "Đặt lại",
    tasksTotal: { "\($0) công việc" },
    addTask: "Thêm công việc",
    editTask: "Chỉnh sửa",
    taskTitle: "Tiêu đề",
    taskTitlePlaceholder: "Nhập tiêu đề công việc...",
    taskCategory: "Danh mục",
    taskPriority: "Ưu tiên",
    taskDate: "Ngày",
    taskTime: "Giờ",
    taskNotes: "Ghi chú",
    taskNotesPlaceholder: "Thêm ghi chú...",
    save: "Lưu",
    cancel: "Hủy",
    quote: "\"Hành trình ngàn dặm bắt đầu từ một bước chân.\"",
    calendarTitle: "Lịch",
    tasksOnDate: { "Công việc ngày \($0) tháng \($1) năm \($2)" },
    profileTitle: "Hồ sơ",
    profileName: "Họ và tên",
    profileEmail: "Email / Số điện thoại",
    profileGoal: "Mục tiêu hàng ngày",
    profileGoalLabel: { "\($0) công việc/ngày" },
    statsTotal: "Tổng cộng",
    statsCompleted: "Hoàn thành",
    statsRate: "Tỷ lệ",
    settingsTitle: "Cài đặt",
    darkMode: "Chế độ tối",
    reminder: "Nhắc nhở trước",
    reminderMinutes: { "\($0) phút" },
    language: "Ngôn ngữ: Tiếng Việt",
    exportTasks: "Xuất dữ liệu",
    importTasks: "Nhập dữ liệu",
    deleteAll: "Xóa tất cả",
    deleteAllConfirm: "Bạn có chắc muốn xóa tất cả công việc? Hành động này không thể hoàn tác.",
    changeQuote: "Thay đổi câu trích dẫn",
    quoteHint: "Nhập câu trích dẫn yêu thích...",
    version: "TaskFlow v1.0 • Made with ❤️",
    getStarted: "Bắt đầu",
    setupTitle: "Chào mừng đến TaskFlow!",
    setupSubtitle: "Hãy thiết lập hồ sơ của bạn",
    yourName: "Họ và tên",
    namePlaceholder: "Nhập tên của bạn",
    emailPhone: "Email / Số điện thoại",
    emailPhonePlaceholder: "Tùy chọn",
    dailyGoal: "Mục tiêu hàng ngày",
    custom: "Tùy chỉnh",
    customGoalTitle: "Mục tiêu tùy chỉnh",
    customGoalHint: "Nhập số (1-99)",
    notificationsTitle: "Thông báo",
    notificationsEmpty: "Chưa có thông báo",
    notificationsEmptySub: "Tạo công việc để nhận nhắc nhở",
    notificationsUpcoming: "Sắp diễn ra",
    notificationsCompleted: "Lịch sử hoàn thành",
    notificationTaskDesc: { "Công việc: \($0) • Danh mục: \($1) • Ưu tiên: \($2)" },
    notificationCompletedDesc: { "Đã hoàn thành lúc \($0)" },
    catWork: "Công việc",
    catPersonal: "Cá nhân",
    catStudy: "Học tập",
    catOther: "Khác",
    priLow: "Thấp",
    priMedium: "Trung bình",
    priHigh: "Cao",
    weekdays: ["T2", "T3", "T4", "T5", "T6", "T7", "CN"],
    months: ["Tháng 1", "Tháng 2", "Tháng 3", "Tháng 4", "Tháng 5", "Tháng 6",
             "Tháng 7", "Tháng 8", "Tháng 9", "Tháng 10", "Tháng 11", "Tháng 12"],
    today: "Hôm nay",
    tomorrow: "Ngày mai",
    noTime: "Chưa đặt giờ",
    delete: "Xóa",
    confirm: "Xác nhận"
)

nonisolated(unsafe) let enStrings = AppStrings(
    appName: "TaskFlow",
    appSubtitle: "Smart task management",
    navHome: "Home",
    navTasks: "Tasks",
    navCalendar: "Calendar",
    navProfile: "Profile",
    greeting: { "Hello, \($0)!" },
    progressCard: "Today's Progress",
    tasksToday: "Today's Tasks",
    tasksCompleted: "Completed",
    categoriesTitle: "Categories",
    seeAll: "See all",
    importantTasks: "Important Tasks",
    upcomingTasks: "Upcoming",
    noTasks: "No tasks yet",
    badgePerfect: "Amazing! 🎉",
    badgeAlmost: "Almost there! 🚀",
    badgeKeepGoing: "Keep going! 💪",
    badgeStart: "Let's start! ✨",
    searchPlaceholder: "Search tasks...",
    filterTitle: "Filter & Sort",
    sortBy: "Sort by",
    sortNewest: "Newest",
    sortOldest: "Oldest",
    sortPriority: "Priority",
    filterCategory: "Category",
    filterAll: "All",
    filterInProgress: "In Progress",
    filterDone: "Done",
    applyFilter: "Apply",
    resetFilter: "Reset",
    tasksTotal: { "\($0) tasks" },
    addTask: "Add Task",
    editTask: "Edit Task",
    taskTitle: "Title",
    taskTitlePlaceholder: "Enter task title...",
    taskCategory: "Category",
    taskPriority: "Priority",
    taskDate: "Date",
    taskTime: "Time",
    taskNotes: "Notes",
    taskNotesPlaceholder: "Add notes...",
    save: "Save",
    cancel: "Cancel",
    quote: "\"A journey of a thousand miles begins with a single step.\"",
    calendarTitle: "Calendar",
    tasksOnDate: { "Tasks on \($1)/\($0)/\($2)" },
    profileTitle: "Profile",
    profileName: "Full Name",
    profileEmail: "Email / Phone",
    profileGoal: "Daily Goal",
    profileGoalLabel: { "\($0) tasks/day" },
    statsTotal: "Total",
    statsCompleted: "Completed",
    statsRate: "Rate",
    settingsTitle: "Settings",
    darkMode: "Dark Mode",
    reminder: "Reminder before",
    reminderMinutes: { "\($0) min" },
    language: "Language: English",
    exportTasks: "Export Data",
    importTasks: "Import Data",
    deleteAll: "Delete All",
    deleteAllConfirm: "Are you sure you want to delete all tasks? This cannot be undone.",
    changeQuote: "Change Quote",
    quoteHint: "Enter your favorite quote...",
    version: "TaskFlow v1.0 • Made with ❤️",
    getStarted: "Get Started",
    setupTitle: "Welcome to TaskFlow!",
    setupSubtitle: "Let's set up your profile",
    yourName: "Full Name",
    namePlaceholder: "Enter your name",
    emailPhone: "Email / Phone",
    emailPhonePlaceholder: "Optional",
    dailyGoal: "Daily Goal",
    custom: "Custom",
    customGoalTitle: "Custom Goal",
    customGoalHint: "Enter number (1-99)",
    notificationsTitle: "Notifications",
    notificationsEmpty: "No notifications yet",
    notificationsEmptySub: "Create tasks to receive reminders",
    notificationsUpcoming: "Upcoming",
    notificationsCompleted: "Completion History",
    notificationTaskDesc: { "Task: \($0) • Category: \($1) • Priority: \($2)" },
    notificationCompletedDesc: { "Completed at \($0)" },
    catWork: "Work",
    catPersonal: "Personal",
    catStudy: "Study",
    catOther: "Other",
    priLow: "Low",
    priMedium: "Medium",
    priHigh: "High",
    weekdays: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
    months: ["January", "February", "March", "April", "May", "June",
             "July", "August", "September", "October", "November", "December"],
    today: "Today",
    tomorrow: "Tomorrow",
    noTime: "No time set",
    delete: "Delete",
    confirm: "Confirm"
)

@MainActor
class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()
    @Published var strings: AppStrings = viStrings
    @Published var language: String = "vi" {
        didSet {
            strings = language == "vi" ? viStrings : enStrings
            UserDefaults.standard.set(language, forKey: "language")
        }
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: "language") ?? "vi"
        language = saved
        strings = saved == "vi" ? viStrings : enStrings
    }

    func toggle() {
        language = language == "vi" ? "en" : "vi"
    }
}
