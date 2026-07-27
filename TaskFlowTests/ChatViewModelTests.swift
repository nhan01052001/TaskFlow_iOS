import XCTest
import SwiftData
@testable import TaskFlow

@MainActor
final class ChatViewModelTests: XCTestCase {
    private func makeChatViewModel() throws -> (ChatViewModel, TaskViewModel, SpendingViewModel) {
        let container = try ModelContainer(
            for: Task.self, SpendingTransaction.self, CustomCategoryRecord.self, ChatMessage.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let taskVM = TaskViewModel(modelContext: context)
        let spendingVM = SpendingViewModel(repository: SDSpendingRepository(context: context))
        let chatVM = ChatViewModel(
            repository: SDChatRepository(context: context),
            taskViewModel: taskVM,
            spendingViewModel: spendingVM,
            localization: LocalizationManager.shared
        )
        return (chatVM, taskVM, spendingVM)
    }

    func testSendPersistsUserAndBotMessages() throws {
        let (chatVM, taskVM, _) = try makeChatViewModel()
        chatVM.send("thêm việc học bài lúc 8h tối mai")

        XCTAssertEqual(chatVM.messages.count, 2)
        XCTAssertTrue(chatVM.messages[0].isFromUser)
        XCTAssertFalse(chatVM.messages[1].isFromUser)
        XCTAssertEqual(taskVM.allTasks.count, 1)
    }

    func testUndoRemovesCreatedTaskAndAddsNotice() throws {
        let (chatVM, taskVM, _) = try makeChatViewModel()
        chatVM.send("thêm việc học bài lúc 8h tối mai")
        let botMessage = chatVM.messages[1]

        chatVM.undo(botMessage)

        XCTAssertTrue(taskVM.allTasks.isEmpty)
        XCTAssertEqual(chatVM.messages.count, 3)
        XCTAssertEqual(chatVM.messages.last?.text, LocalizationManager.shared.strings.chatUndone)
    }

    func testUndoClearsActionTypeAndIsReentrancySafe() throws {
        let (chatVM, taskVM, _) = try makeChatViewModel()
        chatVM.send("thêm việc học bài lúc 8h tối mai")
        let botMessage = chatVM.messages[1]

        chatVM.undo(botMessage)
        XCTAssertNil(botMessage.actionType)
        XCTAssertNil(botMessage.relatedEntityId)
        XCTAssertEqual(chatVM.messages.count, 3)

        // Invoking undo again on the same (now-cleared) message must be a no-op:
        // no duplicate "Đã hoàn tác." notice, no crash from deleting an
        // already-deleted task.
        chatVM.undo(botMessage)
        XCTAssertTrue(taskVM.allTasks.isEmpty)
        XCTAssertEqual(chatVM.messages.count, 3)
    }

    func testIsPremiumUserDefaultsFalse() throws {
        let (chatVM, _, _) = try makeChatViewModel()
        XCTAssertFalse(chatVM.isPremiumUser)
    }
}
