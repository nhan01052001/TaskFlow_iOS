import XCTest
import SwiftData
@testable import TaskFlow

@MainActor
final class ChatDataContextTests: XCTestCase {
    private func makeViewModels() throws -> (TaskViewModel, SpendingViewModel) {
        let container = try ModelContainer(
            for: Task.self, SpendingTransaction.self, CustomCategoryRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let taskVM = TaskViewModel(modelContext: context)
        let spendingVM = SpendingViewModel(repository: SDSpendingRepository(context: context))
        return (taskVM, spendingVM)
    }

    func testSpendingSummaryIncludesTopSpendingDay() throws {
        let (_, spendingVM) = try makeViewModels()
        let cal = Calendar.current
        let today = Date()
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        spendingVM.addTransaction(SpendingTransaction(title: "Ăn uống", amount: -30_000, category: .food, date: today))
        spendingVM.addTransaction(SpendingTransaction(title: "Mua sắm", amount: -200_000, category: .shopping, date: yesterday))

        let summary = ChatDataContext.spendingSummary(spendingViewModel: spendingVM)

        XCTAssertTrue(summary.contains(yesterday.formatted(as: "dd/MM/yyyy")))
        XCTAssertTrue(summary.contains("200000"))
    }

    func testTasksSummaryListsTomorrowsTasks() throws {
        let (taskVM, _) = try makeViewModels()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        _ = taskVM.quickAddTask(
            title: "Họp nhóm", category: "Công việc", priority: "Thấp",
            dueDate: tomorrow, timeStr: "09:00"
        )

        let summary = ChatDataContext.tasksSummary(taskViewModel: taskVM)

        XCTAssertTrue(summary.contains("Công việc ngày mai"))
        XCTAssertTrue(summary.contains("Họp nhóm"))
        XCTAssertTrue(summary.contains("09:00"))
    }

    func testTasksSummaryOmitsTomorrowSectionWhenNothingDue() throws {
        let (taskVM, _) = try makeViewModels()
        _ = taskVM.quickAddTask(
            title: "Việc hôm nay", category: "Công việc", priority: "Thấp",
            dueDate: Date(), timeStr: "09:00"
        )

        let summary = ChatDataContext.tasksSummary(taskViewModel: taskVM)

        XCTAssertFalse(summary.contains("Công việc ngày mai"))
    }
}
