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
    let navSpending: String

    // Greeting
    let goodMorning: String
    let goodAfternoon: String
    let goodEvening: String

    // Home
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
    let taskListTitle: String
    let tasksCountLabel: @Sendable (Int) -> String
    let tasksRemaining: @Sendable (Int) -> String
    let allTasksDoneToday: String
    let progressDescription: @Sendable (Int, Int) -> String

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
    let selectTime: String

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
    let importError: String
    let deleteAll: String
    let deleteAllConfirm: String
    let changeQuote: String
    let quoteHint: String
    let version: String
    let getStarted: String
    let defaultUser: String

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
    let setupGoalHint: String

    // Splash
    let sloganText: String

    // Task Detail
    let taskDetailTitle: String
    let statusCompleted: String
    let statusInProgress: String
    let labelCategory: String
    let labelPriority: String
    let labelTime: String
    let labelNotes: String
    let completedAt: @Sendable (String) -> String

    // Notifications
    let notificationsTitle: String
    let notificationsEmpty: String
    let notificationsEmptySub: String
    let notificationsUpcoming: String
    let notificationsCompleted: String
    let notificationTaskDesc: @Sendable (String, String, String) -> String
    let notificationCompletedDesc: @Sendable (String) -> String
    let notiBefore: String
    let notiTaskCompleted: String
    let notiOverdue: String
    let notiReminder: String
    let notiCompletedTaskDesc: @Sendable (String) -> String
    let notiOverdueTaskDesc: @Sendable (String, Int) -> String
    let notiUpcomingTaskDesc: @Sendable (String, String) -> String
    let notiOverdueDays: @Sendable (Int) -> String
    let notiNoTimeSet: String
    let upcomingStateEmpty: String
    let upcomingStateEmptySub: String

    // Categories
    let catWork: String
    let catPersonal: String
    let catStudy: String
    let catOther: String
    let catHealth: String
    let catShopping: String
    let catFinance: String
    let categoriesNavTitle: String
    let searchCategory: String
    let tasksCountShort: @Sendable (Int) -> String
    let totalCountLabel: @Sendable (Int) -> String
    let doneCountLabel: @Sendable (Int) -> String
    let noTasksInCategory: String
    let addCategoryTitle: String
    let addCategorySubtitle: String
    let addCategoryPlaceholder: String
    let deleteCategory: String
    let deleteCategoryConfirm: @Sendable (String) -> String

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
    let greeting: @Sendable (String) -> String

    // Chat
    let chatTitle: String
    let chatInputPlaceholder: String
    let chatUndo: String
    let chatUndone: String
    let chatUnknownReply: String
    let chatAskTaskTitle: String
    let chatAskAmount: String
    let chatTaskCreated: @Sendable (String, String) -> String
    let chatSpendingCreated: @Sendable (String, String) -> String
    let chatTodayTasksEmpty: String
    let chatTodayTasksHeader: @Sendable (Int) -> String
    let chatSpendingSummary: @Sendable (String, String) -> String
    let chatSpendingTopCategory: @Sendable (String, String) -> String
    let periodToday: String
    let periodWeek: String
    let periodMonth: String
    let chatAIToggleLabel: String
    let chatAIOfflineHint: String
    let chatListeningPlaceholder: String
    let chatSpendingTopDay: @Sendable (String, String) -> String
    let chatNoSpendingData: String
    let chatAIForcedButUnavailable: String
    let chatTasksForDayEmpty: @Sendable (String) -> String
    let chatTasksForDayHeader: @Sendable (Int, String) -> String
    let dayLabelTomorrow: String
    let chatTaskNotFoundForEdit: String
    let chatEditNothingRecognized: String
    let chatEditChangeTime: @Sendable (String) -> String
    let chatEditChangeDate: @Sendable (String) -> String
    let chatEditChangePriority: @Sendable (String) -> String
    let chatTaskUpdated: @Sendable (String, String) -> String
    let chatReadAloudAction: String
    let chatSeenAt: @Sendable (String) -> String
    let chatAutoReadToggleLabel: String
}

// MARK: - Category / Priority helpers

extension AppStrings {
    func localizedCategory(_ canonical: String) -> String {
        switch canonical {
        case "Công việc":  return catWork
        case "Cá nhân":   return catPersonal
        case "Học tập":   return catStudy
        case "Sức khoẻ":  return catHealth
        case "Mua sắm":   return catShopping
        case "Tài chính": return catFinance
        case "Khác":       return catOther
        default:           return canonical
        }
    }

    func localizedPriority(_ canonical: String) -> String {
        switch canonical {
        case "Cao":       return priHigh
        case "Trung bình": return priMedium
        default:           return priLow
        }
    }
}

// MARK: - Vietnamese

nonisolated(unsafe) let viStrings = AppStrings(
    appName: "TaskFlow",
    appSubtitle: "Quản lý công việc thông minh",
    navHome: "Trang chủ",
    navTasks: "Công việc",
    navCalendar: "Lịch",
    navProfile: "Hồ sơ",
    navSpending: "Chi tiêu",
    goodMorning: "Chào buổi sáng",
    goodAfternoon: "Chào buổi chiều",
    goodEvening: "Chào buổi tối",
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
    taskListTitle: "Danh sách công việc",
    tasksCountLabel: { "\($0) công việc" },
    tasksRemaining: { "Bạn còn \($0) công việc cần làm hôm nay" },
    allTasksDoneToday: "Bạn đã hoàn thành tất cả công việc hôm nay 🎉",
    progressDescription: { "Bạn đã hoàn thành \($0) trong \($1) mục tiêu." },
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
    selectTime: "Chọn giờ",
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
    language: "Ngôn ngữ",
    exportTasks: "Xuất dữ liệu",
    importTasks: "Nhập dữ liệu",
    importError: "Không thể đọc file này. Vui lòng chọn đúng file JSON đã xuất từ TaskFlow.",
    deleteAll: "Xóa tất cả",
    deleteAllConfirm: "Bạn có chắc muốn xóa tất cả công việc? Hành động này không thể hoàn tác.",
    changeQuote: "Thay đổi câu trích dẫn",
    quoteHint: "Nhập câu trích dẫn yêu thích...",
    version: "TaskFlow v1.0 • Made with ❤️",
    getStarted: "Bắt đầu",
    defaultUser: "Người dùng",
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
    setupGoalHint: "Chọn số lượng nhiệm vụ bạn muốn hoàn thành mỗi ngày.",
    sloganText: "Quản lý thông minh, sống trọn từng giây",
    taskDetailTitle: "Chi tiết công việc",
    statusCompleted: "Hoàn thành",
    statusInProgress: "Đang thực hiện",
    labelCategory: "Danh mục",
    labelPriority: "Mức độ ưu tiên",
    labelTime: "Thời gian",
    labelNotes: "Ghi chú chi tiết",
    completedAt: { "Hoàn thành lúc \($0)" },
    notificationsTitle: "Thông báo",
    notificationsEmpty: "Chưa có thông báo",
    notificationsEmptySub: "Tạo công việc để nhận nhắc nhở",
    notificationsUpcoming: "Sắp diễn ra",
    notificationsCompleted: "Lịch sử hoàn thành",
    notificationTaskDesc: { "Công việc: \($0) • Danh mục: \($1) • Ưu tiên: \($2)" },
    notificationCompletedDesc: { "Đã hoàn thành lúc \($0)" },
    notiBefore: "Trước đó",
    notiTaskCompleted: "Hoàn thành nhiệm vụ",
    notiOverdue: "Quá hạn",
    notiReminder: "Nhắc nhở công việc",
    notiCompletedTaskDesc: { "Bạn đã hoàn thành công việc \"\($0)\". Tuyệt vời!" },
    notiOverdueTaskDesc: { "Công việc \"\($0)\" đã quá hạn \($1) ngày." },
    notiUpcomingTaskDesc: { "\"\($0)\" sẽ bắt đầu lúc \($1). Vui lòng chuẩn bị." },
    notiOverdueDays: { "\($0) ngày" },
    notiNoTimeSet: "chưa đặt giờ",
    upcomingStateEmpty: "Chưa có thông báo",
    upcomingStateEmptySub: "Các nhắc nhở công việc sẽ hiển thị ở đây",
    catWork: "Công việc",
    catPersonal: "Cá nhân",
    catStudy: "Học tập",
    catOther: "Khác",
    catHealth: "Sức khoẻ",
    catShopping: "Mua sắm",
    catFinance: "Tài chính",
    categoriesNavTitle: "Danh mục",
    searchCategory: "Tìm kiếm danh mục...",
    tasksCountShort: { "\($0) công việc" },
    totalCountLabel: { "\($0) tổng" },
    doneCountLabel: { "\($0) xong" },
    noTasksInCategory: "Chưa có công việc nào",
    addCategoryTitle: "Thêm danh mục",
    addCategorySubtitle: "Tạo mới",
    addCategoryPlaceholder: "Tên danh mục...",
    deleteCategory: "Xóa danh mục",
    deleteCategoryConfirm: { "Bạn có muốn xóa danh mục \"\($0)\"? Các công việc trong danh mục này sẽ không bị xóa." },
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
    confirm: "Xác nhận",
    greeting: { "Xin chào, \($0)!" },
    chatTitle: "Trợ lý TaskFlow",
    chatInputPlaceholder: "Nhắn gì đó...",
    chatUndo: "Hoàn tác",
    chatUndone: "Đã hoàn tác.",
    chatUnknownReply: "Xin lỗi, mình chưa hiểu câu này. Bạn có thể thử: \"thêm việc...\", \"chi ...\", \"hôm nay có việc gì\".",
    chatAskTaskTitle: "Bạn muốn thêm công việc gì?",
    chatAskAmount: "Bạn đã chi bao nhiêu tiền?",
    chatTaskCreated: { title, when in "Đã thêm việc: \(title) (\(when))" },
    chatSpendingCreated: { amount, category in "Đã ghi chi tiêu: \(amount) - \(category)" },
    chatTodayTasksEmpty: "Hôm nay bạn chưa có công việc nào.",
    chatTodayTasksHeader: { count in "Hôm nay bạn có \(count) công việc:" },
    chatSpendingSummary: { period, total in "\(period): bạn đã chi \(total)" },
    chatSpendingTopCategory: { category, amount in "Chi nhiều nhất cho: \(category) (\(amount))" },
    periodToday: "Hôm nay",
    periodWeek: "Tuần này",
    periodMonth: "Tháng này",
    chatAIToggleLabel: "Trợ lý AI",
    chatAIOfflineHint: "Cần kết nối mạng",
    chatListeningPlaceholder: "Đang nghe...",
    chatSpendingTopDay: { date, amount in "Ngày chi tiêu nhiều nhất: \(date) (\(amount))" },
    chatNoSpendingData: "Chưa có dữ liệu chi tiêu để phân tích.",
    chatAIForcedButUnavailable: "Bạn cần bật \"Trợ lý AI\" và có kết nối mạng để dùng \"AI: ...\".",
    chatTasksForDayEmpty: { day in "\(day) bạn chưa có công việc nào." },
    chatTasksForDayHeader: { count, day in "\(day) bạn có \(count) công việc:" },
    dayLabelTomorrow: "Ngày mai",
    chatTaskNotFoundForEdit: "Mình không tìm thấy công việc nào để chỉnh sửa. Bạn nói rõ tên công việc giúp mình nhé.",
    chatEditNothingRecognized: "Bạn muốn đổi giờ, ngày hay độ ưu tiên cho công việc này?",
    chatEditChangeTime: { time in "giờ: \(time)" },
    chatEditChangeDate: { date in "ngày: \(date)" },
    chatEditChangePriority: { priority in "độ ưu tiên: \(priority)" },
    chatTaskUpdated: { title, changes in "Đã cập nhật công việc \"\(title)\" — \(changes)." },
    chatReadAloudAction: "Đọc câu trả lời",
    chatSeenAt: { time in "Đã xem \(time)" },
    chatAutoReadToggleLabel: "Tự động đọc"
)

// MARK: - English

nonisolated(unsafe) let enStrings = AppStrings(
    appName: "TaskFlow",
    appSubtitle: "Smart task management",
    navHome: "Home",
    navTasks: "Tasks",
    navCalendar: "Calendar",
    navProfile: "Profile",
    navSpending: "Spending",
    goodMorning: "Good morning",
    goodAfternoon: "Good afternoon",
    goodEvening: "Good evening",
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
    taskListTitle: "Task List",
    tasksCountLabel: { "\($0) tasks" },
    tasksRemaining: { "You have \($0) tasks left today" },
    allTasksDoneToday: "You've completed all tasks today 🎉",
    progressDescription: { "You've completed \($0) of \($1) goals." },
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
    selectTime: "Select Time",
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
    language: "Language",
    exportTasks: "Export Data",
    importTasks: "Import Data",
    importError: "Couldn't read this file. Please select a valid JSON file exported from TaskFlow.",
    deleteAll: "Delete All",
    deleteAllConfirm: "Are you sure you want to delete all tasks? This cannot be undone.",
    changeQuote: "Change Quote",
    quoteHint: "Enter your favorite quote...",
    version: "TaskFlow v1.0 • Made with ❤️",
    getStarted: "Get Started",
    defaultUser: "User",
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
    setupGoalHint: "Choose how many tasks you want to complete each day.",
    sloganText: "Smart management, live every moment",
    taskDetailTitle: "Task Details",
    statusCompleted: "Completed",
    statusInProgress: "In Progress",
    labelCategory: "Category",
    labelPriority: "Priority",
    labelTime: "Time",
    labelNotes: "Detailed Notes",
    completedAt: { "Completed at \($0)" },
    notificationsTitle: "Notifications",
    notificationsEmpty: "No notifications yet",
    notificationsEmptySub: "Create tasks to receive reminders",
    notificationsUpcoming: "Upcoming",
    notificationsCompleted: "Completion History",
    notificationTaskDesc: { "Task: \($0) • Category: \($1) • Priority: \($2)" },
    notificationCompletedDesc: { "Completed at \($0)" },
    notiBefore: "Earlier",
    notiTaskCompleted: "Task Completed",
    notiOverdue: "Overdue",
    notiReminder: "Task Reminder",
    notiCompletedTaskDesc: { "You've completed \"\($0)\". Great job!" },
    notiOverdueTaskDesc: { "Task \"\($0)\" is \($1) days overdue." },
    notiUpcomingTaskDesc: { "\"\($0)\" starts at \($1). Please prepare." },
    notiOverdueDays: { "\($0) days" },
    notiNoTimeSet: "no time set",
    upcomingStateEmpty: "No notifications",
    upcomingStateEmptySub: "Task reminders will appear here",
    catWork: "Work",
    catPersonal: "Personal",
    catStudy: "Study",
    catOther: "Other",
    catHealth: "Health",
    catShopping: "Shopping",
    catFinance: "Finance",
    categoriesNavTitle: "Categories",
    searchCategory: "Search categories...",
    tasksCountShort: { "\($0) tasks" },
    totalCountLabel: { "\($0) total" },
    doneCountLabel: { "\($0) done" },
    noTasksInCategory: "No tasks yet",
    addCategoryTitle: "Add Category",
    addCategorySubtitle: "Create new",
    addCategoryPlaceholder: "Category name...",
    deleteCategory: "Delete Category",
    deleteCategoryConfirm: { "Delete category \"\($0)\"? Tasks in this category will not be deleted." },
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
    confirm: "Confirm",
    greeting: { "Hello, \($0)!" },
    chatTitle: "TaskFlow Assistant",
    chatInputPlaceholder: "Type something...",
    chatUndo: "Undo",
    chatUndone: "Undone.",
    chatUnknownReply: "Sorry, I didn't understand that. Try: \"add task...\", \"spent...\", \"what's on today\".",
    chatAskTaskTitle: "What task would you like to add?",
    chatAskAmount: "How much did you spend?",
    chatTaskCreated: { title, when in "Added task: \(title) (\(when))" },
    chatSpendingCreated: { amount, category in "Logged spending: \(amount) - \(category)" },
    chatTodayTasksEmpty: "You have no tasks today.",
    chatTodayTasksHeader: { count in "You have \(count) task(s) today:" },
    chatSpendingSummary: { period, total in "\(period): you've spent \(total)" },
    chatSpendingTopCategory: { category, amount in "Most spent on: \(category) (\(amount))" },
    periodToday: "Today",
    periodWeek: "This week",
    periodMonth: "This month",
    chatAIToggleLabel: "AI Assistant",
    chatAIOfflineHint: "Requires internet connection",
    chatListeningPlaceholder: "Listening...",
    chatSpendingTopDay: { date, amount in "Highest spending day: \(date) (\(amount))" },
    chatNoSpendingData: "No spending data to analyze yet.",
    chatAIForcedButUnavailable: "Turn on \"AI Assistant\" and connect to the internet to use \"AI: ...\".",
    chatTasksForDayEmpty: { day in "You have no tasks \(day)." },
    chatTasksForDayHeader: { count, day in "You have \(count) task(s) \(day):" },
    dayLabelTomorrow: "tomorrow",
    chatTaskNotFoundForEdit: "I couldn't find a matching task to edit. Could you name it more specifically?",
    chatEditNothingRecognized: "Would you like to change the time, date, or priority for this task?",
    chatEditChangeTime: { time in "time: \(time)" },
    chatEditChangeDate: { date in "date: \(date)" },
    chatEditChangePriority: { priority in "priority: \(priority)" },
    chatTaskUpdated: { title, changes in "Updated task \"\(title)\" — \(changes)." },
    chatReadAloudAction: "Read aloud",
    chatSeenAt: { time in "Seen \(time)" },
    chatAutoReadToggleLabel: "Auto-read"
)

// MARK: - Localization Manager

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
