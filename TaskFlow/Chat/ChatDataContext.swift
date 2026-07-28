import Foundation

/// Builds compact, plain-text summaries of the user's real local data to
/// send alongside a chat question when it's routed to the networked AI —
/// so answers about spending/tasks are grounded in actual numbers instead
/// of generic advice. Never sent unless the user explicitly enabled AI and
/// the request was already going to be networked.
enum ChatDataContext {
    /// Caps how many raw transactions/tasks are listed, to keep the request
    /// payload small — recent items matter most for "this week/month"
    /// questions, so we take the most recent ones.
    private static let maxItems = 120

    static func spendingContext(spendingViewModel: SpendingViewModel) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"

        let recent = spendingViewModel.transactions
            .filter { $0.isExpense }
            .sorted { $0.date > $1.date }
            .prefix(maxItems)

        guard !recent.isEmpty else {
            return "Người dùng chưa có giao dịch chi tiêu nào được ghi nhận."
        }

        let lines = recent.map { tx in
            "\(formatter.string(from: tx.date)) | \(tx.category.rawValue) | \(Int(abs(tx.amount)))đ"
        }.joined(separator: "\n")

        return """
        Danh sách chi tiêu gần đây của người dùng (ngày | danh mục | số tiền), mới nhất trước:
        \(lines)
        """
    }

    static func tasksContext(taskViewModel: TaskViewModel) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"

        let recent = taskViewModel.allTasks
            .sorted { $0.dueDate > $1.dueDate }
            .prefix(maxItems)

        guard !recent.isEmpty else {
            return "Người dùng chưa có công việc nào được tạo."
        }

        let lines = recent.map { task in
            let status = task.isCompleted ? "Đã xong" : "Chưa xong"
            let time = task.timeStr.isEmpty ? "" : " \(task.timeStr)"
            return "\(formatter.string(from: task.dueDate))\(time) | \(task.title) | \(task.category) | \(status)"
        }.joined(separator: "\n")

        return """
        Danh sách công việc của người dùng (ngày giờ | tên việc | danh mục | trạng thái):
        \(lines)
        """
    }
}
