import XCTest
import SwiftData
@testable import TaskFlow

@MainActor
final class ChatIntentHandlerTests: XCTestCase {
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

    func testCreateTaskCreatesTaskWithCanonicalCategory() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "thêm việc học bài lúc 8h tối mai",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.actionType, "task_created")
        XCTAssertNotNil(reply.relatedEntityId)
        XCTAssertEqual(taskVM.allTasks.count, 1)
        XCTAssertEqual(taskVM.allTasks.first?.title, "học bài")
        XCTAssertEqual(taskVM.allTasks.first?.category, "Học tập")
        XCTAssertEqual(taskVM.allTasks.first?.timeStr, "20:00")
    }

    func testCreateTaskWithEmailInTitleIsNotMisdetectedAsTomorrow() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        _ = ChatIntentHandler.respond(
            to: "thêm việc gửi email cho sếp",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(taskVM.allTasks.count, 1)
        let task = try XCTUnwrap(taskVM.allTasks.first)
        XCTAssertEqual(task.title, "gửi email cho sếp")
        XCTAssertTrue(task.dueDate.isSameDay(as: Date()))
    }

    func testCreateSpendingCreatesNegativeAmountWithCanonicalCategory() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "chi 50k ăn sáng",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.actionType, "spending_created")
        XCTAssertEqual(spendingVM.transactions.count, 1)
        XCTAssertEqual(spendingVM.transactions.first?.amount, -50000)
        XCTAssertEqual(spendingVM.transactions.first?.category, .food)
    }

    func testQueryTasksTodayReportsEmptyWhenNoneExist() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "hôm nay có việc gì",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.text, LocalizationManager.shared.strings.chatTodayTasksEmpty)
        XCTAssertNil(reply.actionType)
    }

    func testFAQReturnsMatchedAnswer() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "làm sao để đổi ngôn ngữ",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertTrue(reply.text.contains("Ngôn ngữ"))
    }

    func testQuerySpendingReportsTodayTotalAndTopCategory() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        spendingVM.addTransaction(SpendingTransaction(title: "Ăn uống", amount: -30_000, category: .food))
        spendingVM.addTransaction(SpendingTransaction(title: "Di chuyển", amount: -10_000, category: .transport))

        let reply = ChatIntentHandler.respond(
            to: "hôm nay chi bao nhiêu",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )

        let strings = LocalizationManager.shared.strings
        XCTAssertTrue(reply.text.contains(strings.periodToday))
        XCTAssertTrue(reply.text.contains(40_000.0.toCurrency()))
        XCTAssertTrue(reply.text.contains(SpendingCategory.food.rawValue))
        XCTAssertTrue(reply.text.contains(30_000.0.toCurrency()))
    }

    func testQuerySpendingTopDayReportsHighestSpendingDate() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let cal = Calendar.current
        let today = Date()
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        spendingVM.addTransaction(SpendingTransaction(title: "Ăn uống", amount: -30_000, category: .food, date: today))
        spendingVM.addTransaction(SpendingTransaction(title: "Mua sắm", amount: -200_000, category: .shopping, date: yesterday))

        let reply = ChatIntentHandler.respond(
            to: "Có thể cho tôi biết ngày nào chi tiêu nhiều nhất không?",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )

        XCTAssertTrue(reply.text.contains(200_000.0.toCurrency()))
        XCTAssertTrue(reply.text.contains(yesterday.formatted(as: "dd/MM/yyyy")))
    }

    func testQueryTasksTodayListsExistingTask() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        _ = taskVM.quickAddTask(
            title: "Họp nhóm", category: "Công việc", priority: "Thấp",
            dueDate: Date(), timeStr: "09:00"
        )

        let reply = ChatIntentHandler.respond(
            to: "hôm nay có việc gì",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )

        XCTAssertTrue(reply.text.contains("Họp nhóm"))
        XCTAssertTrue(reply.text.contains("09:00"))
        XCTAssertNil(reply.actionType)
    }

    func testUnknownFallsBackToUnknownReply() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "xyz random gibberish 123",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.text, LocalizationManager.shared.strings.chatUnknownReply)
    }
}
