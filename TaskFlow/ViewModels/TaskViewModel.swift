import Foundation
import SwiftData
import SwiftUI
import Combine
import WidgetKit

@MainActor
class TaskViewModel: ObservableObject {
    private var modelContext: ModelContext

    // Profile state
    @Published var userName: String = ""
    @Published var userEmail: String = ""
    @Published var userAvatarUrl: String = ""
    @Published var userQuote: String = ""
    @Published var dailyGoal: Int = 5
    @Published var isSetupComplete: Bool = false
    @Published var isDarkMode: Bool = false
    @Published var language: String = "vi"
    @Published var notificationOffset: Int = 10

    // Tasks state
    @Published var allTasks: [Task] = []

    // UI state
    @Published var searchQuery: String = ""
    @Published var selectedFilterStatus: String = "all"
    @Published var selectedCalendarDate: Date = Date().startOfDay

    // Form state
    @Published var formTitle: String = ""
    @Published var formCategory: String = "Công việc"
    @Published var formPriority: String = "Thấp"
    @Published var formDate: Date = Date().startOfDay
    @Published var formTime: String = ""
    @Published var formNotes: String = ""
    @Published var editingTask: Task? = nil

    private let prefs = UserDefaults.taskflowSuite

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadProfile()
        fetchTasks()
        NotificationHelper.shared.requestPermission()
    }

    func fetchTasks() {
        do {
            let descriptor = FetchDescriptor<Task>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
            allTasks = try modelContext.fetch(descriptor)
        } catch {
            allTasks = []
        }
        syncWidgetData()
    }

    // MARK: - Filtered Tasks

    var filteredTasks: [Task] {
        var tasks = allTasks

        if !searchQuery.isEmpty {
            let q = searchQuery.lowercased()
            tasks = tasks.filter {
                $0.title.lowercased().contains(q) ||
                $0.category.lowercased().contains(q) ||
                $0.notes.lowercased().contains(q)
            }
        }

        switch selectedFilterStatus {
        case "inprogress": tasks = tasks.filter { !$0.isCompleted }
        case "done": tasks = tasks.filter { $0.isCompleted }
        default: break
        }

        return tasks
    }

    var todayTasks: [Task] {
        allTasks.filter { $0.dueDate.isSameDay(as: Date()) }
    }

    var importantTasks: [Task] {
        allTasks.filter { !$0.isCompleted && ($0.priority == "Cao" || $0.priority == "Trung bình") }
            .sorted { $0.priorityOrder < $1.priorityOrder }
            .prefix(3)
            .map { $0 }
    }

    var upcomingTasks: [Task] {
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date().startOfDay)!
        return allTasks.filter { $0.dueDate.isSameDay(as: tomorrow) && !$0.isCompleted }
            .prefix(2).map { $0 }
    }

    var calendarTasks: [Task] {
        allTasks.filter { $0.dueDate.isSameDay(as: selectedCalendarDate) }
    }

    var completedCount: Int { todayTasks.filter { $0.isCompleted }.count }
    var totalCount: Int { todayTasks.count }

    // MARK: - Task Operations

    func toggleCompletion(_ task: Task) {
        if task.isCompleted {
            task.isCompleted = false
            task.completedTimeStr = nil
            NotificationHelper.shared.scheduleNotification(for: task, offsetMinutes: notificationOffset)
        } else {
            task.isCompleted = true
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            task.completedTimeStr = formatter.string(from: Date())
            NotificationHelper.shared.cancelNotification(for: task.id)
        }
        saveContext()
        fetchTasks()
    }

    @discardableResult
    func quickAddTask(title: String, category: String, priority: String, dueDate: Date, timeStr: String, notes: String = "") -> Task {
        let task = Task(title: title, category: category, priority: priority, dueDate: dueDate.startOfDay, timeStr: timeStr, notes: notes)
        modelContext.insert(task)
        saveContext()
        NotificationHelper.shared.scheduleNotification(for: task, offsetMinutes: notificationOffset)
        fetchTasks()
        return task
    }

    func saveTask() {
        if let editing = editingTask {
            editing.title = formTitle
            editing.category = formCategory
            editing.priority = formPriority
            editing.dueDate = formDate.startOfDay
            editing.timeStr = formTime
            editing.notes = formNotes
            NotificationHelper.shared.cancelNotification(for: editing.id)
            NotificationHelper.shared.scheduleNotification(for: editing, offsetMinutes: notificationOffset)
        } else {
            let task = Task(
                title: formTitle,
                category: formCategory,
                priority: formPriority,
                dueDate: formDate.startOfDay,
                timeStr: formTime,
                notes: formNotes
            )
            modelContext.insert(task)
            saveContext()
            NotificationHelper.shared.scheduleNotification(for: task, offsetMinutes: notificationOffset)
            fetchTasks()
        }
        saveContext()
        fetchTasks()
        resetForm()
    }

    func deleteTask(_ task: Task) {
        NotificationHelper.shared.cancelNotification(for: task.id)
        modelContext.delete(task)
        saveContext()
        fetchTasks()
    }

    func deleteAllTasks() {
        allTasks.forEach {
            NotificationHelper.shared.cancelNotification(for: $0.id)
            modelContext.delete($0)
        }
        saveContext()
        fetchTasks()
    }

    /// Persists in-place mutations already applied to `task` (e.g. from a
    /// chat edit command) without touching the form-editing state used by
    /// the manual task-edit screen (`prepareEdit`/`saveTask`).
    func applyEdit(_ task: Task) {
        NotificationHelper.shared.cancelNotification(for: task.id)
        NotificationHelper.shared.scheduleNotification(for: task, offsetMinutes: notificationOffset)
        saveContext()
        fetchTasks()
    }

    func prepareEdit(_ task: Task) {
        editingTask = task
        formTitle = task.title
        formCategory = task.category
        formPriority = task.priority
        formDate = task.dueDate
        formTime = task.timeStr
        formNotes = task.notes
    }

    func resetForm() {
        editingTask = nil
        formTitle = ""
        formCategory = "Công việc"
        formPriority = "Thấp"
        formDate = Date().startOfDay
        formTime = ""
        formNotes = ""
    }

    // MARK: - Import / Export

    func exportToJSON() -> String? {
        let taskDTOs = allTasks.map { t in
            TaskBackupDTO(
                id: t.id.uuidString, title: t.title, category: t.category,
                priority: t.priority, dueDate: t.dueDate.timeIntervalSince1970,
                timeStr: t.timeStr, notes: t.notes, isCompleted: t.isCompleted,
                completedTimeStr: t.completedTimeStr,
                createdAt: t.createdAt.timeIntervalSince1970
            )
        }
        let settings = SettingsBackupDTO(
            userName: userName, userEmail: userEmail, userQuote: userQuote,
            dailyGoal: dailyGoal, language: language, notificationOffset: notificationOffset
        )
        let backup = AppBackup(tasks: taskDTOs, settings: settings)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(backup) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    func importFromJSON(_ json: String) -> Bool {
        guard let data = json.data(using: .utf8) else { return false }

        if let backup = try? JSONDecoder().decode(AppBackup.self, from: data) {
            for dto in backup.tasks {
                let task = Task(
                    id: UUID(uuidString: dto.id) ?? UUID(), title: dto.title,
                    category: dto.category, priority: dto.priority,
                    dueDate: Date(timeIntervalSince1970: dto.dueDate),
                    timeStr: dto.timeStr, notes: dto.notes,
                    isCompleted: dto.isCompleted, completedTimeStr: dto.completedTimeStr,
                    createdAt: Date(timeIntervalSince1970: dto.createdAt)
                )
                modelContext.insert(task)
            }
            saveContext(); fetchTasks(); return true
        }

        // Legacy [TaskCodable] fallback
        if let items = try? JSONDecoder().decode([TaskCodable].self, from: data) {
            items.forEach { item in
                let task = Task(
                    id: UUID(uuidString: item.id) ?? UUID(), title: item.title,
                    category: item.category, priority: item.priority,
                    dueDate: Date(timeIntervalSince1970: item.dueDate / 1000),
                    timeStr: item.timeStr, notes: item.notes,
                    isCompleted: item.isCompleted, completedTimeStr: item.completedTimeStr
                )
                modelContext.insert(task)
            }
            saveContext(); fetchTasks()
            return true
        }

        return false
    }

    // MARK: - Profile

    func saveProfile(name: String, email: String, goal: Int, avatarUrl: String) {
        userName = name
        userEmail = email
        dailyGoal = goal
        userAvatarUrl = avatarUrl
        isSetupComplete = true
        prefs.userName = name
        prefs.userEmail = email
        prefs.dailyGoal = goal
        prefs.userAvatarUrl = avatarUrl
        prefs.isSetupComplete = true
    }

    func saveQuote(_ quote: String) {
        userQuote = quote
        prefs.userQuote = quote
    }

    func toggleDarkMode() {
        isDarkMode.toggle()
        prefs.isDarkMode = isDarkMode
    }

    func toggleLanguage() {
        language = language == "vi" ? "en" : "vi"
        prefs.language = language
        LocalizationManager.shared.language = language
    }

    func saveNotificationOffset(_ minutes: Int) {
        notificationOffset = minutes
        prefs.notificationOffset = minutes
        NotificationHelper.shared.rescheduleAll(tasks: allTasks, offsetMinutes: minutes)
    }

    private func loadProfile() {
        userName = prefs.userName
        userEmail = prefs.userEmail
        userAvatarUrl = prefs.userAvatarUrl
        userQuote = prefs.userQuote
        dailyGoal = prefs.dailyGoal
        isSetupComplete = prefs.isSetupComplete
        isDarkMode = prefs.isDarkMode
        language = prefs.language
        notificationOffset = prefs.notificationOffset
    }

    private func saveContext() {
        try? modelContext.save()
    }

    // MARK: - Widget Data

    private func syncWidgetData() {
        struct WidgetTaskData: Codable {
            let id: String
            let title: String
            let isCompleted: Bool
            let timeStr: String
        }

        let today = allTasks
            .filter { $0.dueDate.isSameDay(as: Date()) }
            .map { WidgetTaskData(id: $0.id.uuidString, title: $0.title, isCompleted: $0.isCompleted, timeStr: $0.timeStr) }

        if let data = try? JSONEncoder().encode(today),
           let defaults = UserDefaults(suiteName: "group.KC4AHW89F6.taskflow") {
            defaults.set(data, forKey: "widget_tasks")
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
