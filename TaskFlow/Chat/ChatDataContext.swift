import Foundation

/// Builds compact, ALREADY-COMPUTED summaries of the user's local data for
/// the `.advice` intent — the only place the networked AI is given any data
/// at all. This is deliberate: per the app's AI architecture, Swift is the
/// only thing allowed to do arithmetic over the user's records (accurate,
/// deterministic, free, works offline); AI never receives raw transaction
/// or task lists and is never asked to sum/count anything itself — only to
/// explain or advise on numbers Swift already computed.
@MainActor
enum ChatDataContext {
    static func spendingSummary(spendingViewModel: SpendingViewModel) -> String {
        let cal = Calendar.current
        let now = Date()

        let expensesThisMonth = spendingViewModel.transactions.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            let nowC = cal.dateComponents([.year, .month], from: now)
            return c.year == nowC.year && c.month == nowC.month && $0.isExpense
        }

        let totalThisWeek = spendingViewModel.totalThisWeek
        let totalThisMonth = spendingViewModel.totalThisMonth

        let byCategory = Dictionary(grouping: expensesThisMonth, by: { $0.category.rawValue })
            .mapValues { $0.reduce(0) { $0 + abs($1.amount) } }
        let topCategory = byCategory.max { $0.value < $1.value }

        let dayOfMonth = max(cal.component(.day, from: now), 1)
        let avgPerDay = totalThisMonth / Double(dayOfMonth)

        var lines = [
            "Tổng chi tiêu tuần này: \(Int(totalThisWeek))đ",
            "Tổng chi tiêu tháng này: \(Int(totalThisMonth))đ",
            "Trung bình mỗi ngày trong tháng: \(Int(avgPerDay))đ",
        ]
        if let topCategory {
            lines.append("Danh mục chi nhiều nhất tháng này: \(topCategory.key) (\(Int(topCategory.value))đ)")
        }

        // Without this, AI-routed questions like "ngày nào chi nhiều nhất"
        // (via the "AI:" prefix or an AI-classified advice fallback) had no
        // day-level fact to work with, even though the local handler
        // already computes the exact same thing for its own reply path.
        let byDay = Dictionary(grouping: expensesThisMonth) { cal.startOfDay(for: $0.date) }
            .mapValues { $0.reduce(0) { $0 + abs($1.amount) } }
        if let topDay = byDay.max(by: { $0.value < $1.value }) {
            lines.append("Ngày chi tiêu nhiều nhất tháng này: \(topDay.key.formatted(as: "dd/MM/yyyy")) (\(Int(topDay.value))đ)")
        }

        if expensesThisMonth.isEmpty {
            lines.append("Chưa có giao dịch chi tiêu nào trong tháng này.")
        }
        return lines.joined(separator: "\n")
    }

    static func tasksSummary(taskViewModel: TaskViewModel) -> String {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())

        let all = taskViewModel.allTasks
        let completed = all.filter(\.isCompleted).count
        let pending = all.count - completed
        let overdue = all.filter { !$0.isCompleted && cal.startOfDay(for: $0.dueDate) < today }.count

        let byCategory = Dictionary(grouping: all, by: { $0.category }).mapValues(\.count)
        let topCategory = byCategory.max { $0.value < $1.value }

        var lines = [
            "Tổng số công việc: \(all.count)",
            "Đã hoàn thành: \(completed)",
            "Chưa hoàn thành: \(pending)",
            "Quá hạn: \(overdue)",
        ]
        if let topCategory {
            lines.append("Danh mục có nhiều việc nhất: \(topCategory.key) (\(topCategory.value) việc)")
        }

        // Counts alone can't answer "what's due tomorrow" — this is still
        // Swift listing exact titles/times it already has, not AI guessing,
        // so it doesn't violate the "AI never computes" rule.
        guard let tomorrow = cal.date(byAdding: .day, value: 1, to: today) else {
            return lines.joined(separator: "\n")
        }
        let tomorrowTasks = all.filter { cal.isDate($0.dueDate, inSameDayAs: tomorrow) }
        if !tomorrowTasks.isEmpty {
            lines.append("Công việc ngày mai:")
            lines.append(contentsOf: tomorrowTasks.map { "- \($0.title) (\($0.timeStr))" })
        }

        return lines.joined(separator: "\n")
    }
}
