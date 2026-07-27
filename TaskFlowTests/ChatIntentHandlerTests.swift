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
