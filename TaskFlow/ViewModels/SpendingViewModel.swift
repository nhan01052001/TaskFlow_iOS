import SwiftUI
import Combine

@MainActor
class SpendingViewModel: ObservableObject {

    // MARK: - Published
    @Published var transactions: [SpendingTransaction] = []
    @Published var selectedPeriod: ChartPeriod = .week
    @Published var selectedCategory: SpendingCategory = .all

    // MARK: - Repository
    private let repository: SpendingRepository

    init(repository: SpendingRepository) {
        self.repository = repository
        fetchTransactions()
    }

    func fetchTransactions() {
        transactions = repository.fetchAll()
    }

    // MARK: - Computed

    /// Tổng chi tiêu tháng hiện tại (chỉ expense)
    var totalThisMonth: Double {
        let comps = Calendar.current.dateComponents([.year, .month], from: Date())
        return transactions
            .filter {
                let c = Calendar.current.dateComponents([.year, .month], from: $0.date)
                return c.year == comps.year && c.month == comps.month && $0.isExpense
            }
            .reduce(0) { $0 + abs($1.amount) }
    }

    /// % thay đổi so với tháng trước (âm = giảm, dương = tăng)
    var monthlyChangePercent: Double {
        let cal = Calendar.current
        let now = Date()
        let thisComps = cal.dateComponents([.year, .month], from: now)

        guard let prevMonth = cal.date(byAdding: .month, value: -1, to: now) else { return 0 }
        let prevComps = cal.dateComponents([.year, .month], from: prevMonth)

        let thisTotal = transactions.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            return c.year == thisComps.year && c.month == thisComps.month && $0.isExpense
        }.reduce(0) { $0 + abs($1.amount) }

        let prevTotal = transactions.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            return c.year == prevComps.year && c.month == prevComps.month && $0.isExpense
        }.reduce(0) { $0 + abs($1.amount) }

        guard prevTotal > 0 else { return 0 }
        return (thisTotal - prevTotal) / prevTotal * 100
    }

    /// Chi tiêu hôm nay
    var totalToday: Double {
        let today = Calendar.current.startOfDay(for: Date())
        return transactions
            .filter { Calendar.current.startOfDay(for: $0.date) == today && $0.isExpense }
            .reduce(0) { $0 + abs($1.amount) }
    }

    /// Chi tiêu tuần này
    var totalThisWeek: Double {
        guard let weekStart = Calendar.current.date(
            from: Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        ) else { return 0 }
        return transactions
            .filter { $0.date >= weekStart && $0.isExpense }
            .reduce(0) { $0 + abs($1.amount) }
    }

    // MARK: - Chart Data

    var chartData: [ChartDataPoint] {
        switch selectedPeriod {
        case .day:   return dayChartData()
        case .week:  return weekChartData()
        case .month: return monthChartData()
        }
    }

    private func dayChartData() -> [ChartDataPoint] {
        // 24 giờ hôm nay, gộp theo giờ chẵn (0,4,8,12,16,20)
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let slots: [Int] = [0, 4, 8, 12, 16, 20]
        return slots.map { hour in
            guard let slotStart = cal.date(byAdding: .hour, value: hour, to: todayStart),
                  let slotEnd   = cal.date(byAdding: .hour, value: hour + 4, to: todayStart) else {
                return ChartDataPoint(label: "\(hour)h", amount: 0, date: todayStart)
            }
            let total = transactions
                .filter { $0.date >= slotStart && $0.date < slotEnd && $0.isExpense }
                .reduce(0) { $0 + abs($1.amount) }
            return ChartDataPoint(label: "\(hour)h", amount: total, date: slotStart)
        }
    }

    private func weekChartData() -> [ChartDataPoint] {
        let cal = Calendar.current
        guard let weekStart = cal.date(
            from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        ) else { return [] }
        let labels = ["T2","T3","T4","T5","T6","T7","CN"]
        return (0..<7).map { offset in
            let dayStart = cal.date(byAdding: .day, value: offset, to: weekStart) ?? weekStart
            let dayEnd   = cal.date(byAdding: .day, value: offset + 1, to: weekStart) ?? weekStart
            let total = transactions
                .filter { $0.date >= dayStart && $0.date < dayEnd && $0.isExpense }
                .reduce(0) { $0 + abs($1.amount) }
            return ChartDataPoint(label: labels[offset], amount: total, date: dayStart)
        }
    }

    private func monthChartData() -> [ChartDataPoint] {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: Date())
        guard let monthStart = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: Date()) else { return [] }

        // Gộp thành 4 tuần
        let daysInMonth = range.count
        let chunkSize = max(1, daysInMonth / 4)
        return (0..<4).compactMap { week in
            let startDay = week * chunkSize
            let endDay   = week == 3 ? daysInMonth : startDay + chunkSize
            guard let start = cal.date(byAdding: .day, value: startDay, to: monthStart),
                  let end   = cal.date(byAdding: .day, value: endDay,   to: monthStart) else { return nil }
            let total = transactions
                .filter { $0.date >= start && $0.date < end && $0.isExpense }
                .reduce(0) { $0 + abs($1.amount) }
            return ChartDataPoint(label: "T\(week+1)", amount: total, date: start)
        }
    }

    // MARK: - Recent Transactions (5 giao dịch mới nhất)

    var recentTransactions: [SpendingTransaction] {
        transactions.sorted { $0.date > $1.date }.prefix(5).map { $0 }
    }

    // MARK: - Filtered (AllSpending screen)

    var filteredTransactions: [SpendingTransaction] {
        transactions
            .filter { selectedCategory == .all || $0.category == selectedCategory }
            .sorted { $0.date > $1.date }
    }

    /// Group theo ngày
    var groupedTransactions: [(key: Date, value: [SpendingTransaction])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filteredTransactions) {
            cal.startOfDay(for: $0.date)
        }
        return dict.sorted { $0.key > $1.key }
    }

    // MARK: - CRUD

    func addTransaction(_ t: SpendingTransaction) {
        repository.insert(t)
        repository.save()
        fetchTransactions()
    }

    func deleteTransaction(_ t: SpendingTransaction) {
        repository.delete(t)
        repository.save()
        fetchTransactions()
    }

    func updateTransaction(_ t: SpendingTransaction) {
        repository.save()
        fetchTransactions()
    }

    // MARK: - Export / Import

    func exportToJSON() -> String? {
        let dtos = transactions.map { SpendingBackupDTO(id: $0.id.uuidString, title: $0.title, amount: $0.amount, categoryRaw: $0.categoryRaw, date: $0.date.timeIntervalSince1970, note: $0.note) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(dtos) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Formatter helpers

extension Double {
    func toCurrency() -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        fmt.groupingSeparator = "."
        fmt.maximumFractionDigits = 0
        let str = fmt.string(from: NSNumber(value: abs(self))) ?? "0"
        return "\(str)đ"
    }
}

extension Date {
    func dayStart() -> Date { Calendar.current.startOfDay(for: self) }

    func sectionHeader() -> String {
        let cal = Calendar.current
        if cal.isDateInToday(self) { return "Hôm nay" }
        if cal.isDateInYesterday(self) { return "Hôm qua" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "d 'Th'M, yyyy"
        return fmt.string(from: self)
    }

    func sectionSubtitle() -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "d 'Tháng' M, yyyy"
        return fmt.string(from: self)
    }

    func timeString() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return fmt.string(from: self)
    }

    func relativeTime() -> String {
        let cal = Calendar.current
        if cal.isDateInToday(self) { return "Hôm nay, \(timeString())" }
        if cal.isDateInYesterday(self) { return "Hôm qua, \(timeString())" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "d 'Th'M, HH:mm"
        return fmt.string(from: self)
    }
}
