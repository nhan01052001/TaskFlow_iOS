import XCTest
import SwiftData
@testable import TaskFlow

final class ChatRepositoryTests: XCTestCase {
    private func makeInMemoryContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: ChatMessage.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    func testInsertFetchDelete() throws {
        let context = try makeInMemoryContext()
        let repo = SDChatRepository(context: context)

        let first = ChatMessage(text: "hi", isFromUser: true, createdAt: Date(timeIntervalSince1970: 100))
        let second = ChatMessage(text: "hello back", isFromUser: false, createdAt: Date(timeIntervalSince1970: 200))
        repo.insert(first)
        repo.insert(second)
        repo.save()

        let fetched = repo.fetchAll()
        XCTAssertEqual(fetched.map(\.text), ["hi", "hello back"])

        repo.delete(first)
        repo.save()
        XCTAssertEqual(repo.fetchAll().map(\.text), ["hello back"])
    }
}
