import Foundation

struct AppBackup: Codable {
    let schemaVersion: Int
    let exportedAt: Double  // timeIntervalSince1970
    var tasks: [TaskBackupDTO]
    var spending: [SpendingBackupDTO]
    var customCategories: [CategoryBackupDTO]
    var settings: SettingsBackupDTO

    init(tasks: [TaskBackupDTO] = [], spending: [SpendingBackupDTO] = [],
         customCategories: [CategoryBackupDTO] = [], settings: SettingsBackupDTO) {
        schemaVersion = 1
        exportedAt = Date().timeIntervalSince1970
        self.tasks = tasks; self.spending = spending
        self.customCategories = customCategories; self.settings = settings
    }
}

struct TaskBackupDTO: Codable {
    var id: String; var title: String; var category: String; var priority: String
    var dueDate: Double; var timeStr: String; var notes: String
    var isCompleted: Bool; var completedTimeStr: String?; var createdAt: Double
}

struct SpendingBackupDTO: Codable {
    var id: String; var title: String; var amount: Double
    var categoryRaw: String; var date: Double; var note: String
}

struct CategoryBackupDTO: Codable {
    var key: String; var icon: String; var colorHex: String
    var lightColorHex: String; var sortOrder: Int
}

struct SettingsBackupDTO: Codable {
    var userName: String; var userEmail: String; var userQuote: String
    var dailyGoal: Int; var language: String; var notificationOffset: Int
}
