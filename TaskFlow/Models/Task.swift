import Foundation
import SwiftData

@Model
final class Task {
    @Attribute(.unique) var id: UUID
    var title: String
    var category: String
    var priority: String
    var dueDate: Date
    var timeStr: String
    var notes: String
    var isCompleted: Bool
    var completedTimeStr: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        category: String = "Công việc",
        priority: String = "Thấp",
        dueDate: Date = Date(),
        timeStr: String = "",
        notes: String = "",
        isCompleted: Bool = false,
        completedTimeStr: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.priority = priority
        self.dueDate = dueDate
        self.timeStr = timeStr
        self.notes = notes
        self.isCompleted = isCompleted
        self.completedTimeStr = completedTimeStr
        self.createdAt = createdAt
    }
}

extension Task {
    var priorityOrder: Int {
        switch priority {
        case "Cao": return 0
        case "Trung bình": return 1
        default: return 2
        }
    }

    var categoryColor: String {
        switch category {
        case "Công việc": return "primary"
        case "Cá nhân": return "secondary"
        case "Học tập": return "tertiary"
        default: return "outline"
        }
    }

    var priorityColor: String {
        switch priority {
        case "Cao": return "error"
        case "Trung bình": return "warning"
        default: return "success"
        }
    }

    func dueDateFormatted() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: dueDate)
    }

    func toCodable() -> TaskCodable {
        TaskCodable(
            id: id.uuidString,
            title: title,
            category: category,
            priority: priority,
            dueDate: dueDate.timeIntervalSince1970 * 1000,
            timeStr: timeStr,
            notes: notes,
            isCompleted: isCompleted,
            completedTimeStr: completedTimeStr
        )
    }
}

struct TaskCodable: Codable {
    var id: String
    var title: String
    var category: String
    var priority: String
    var dueDate: Double
    var timeStr: String
    var notes: String
    var isCompleted: Bool
    var completedTimeStr: String?
}
