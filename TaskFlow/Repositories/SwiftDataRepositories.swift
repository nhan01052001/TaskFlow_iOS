import Foundation
import SwiftData

final class SDTaskRepository: TaskRepository {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }
    func insert(_ task: Task) { context.insert(task) }
    func delete(_ task: Task) { context.delete(task) }
    func save() { try? context.save() }
}

final class SDSpendingRepository: SpendingRepository {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func fetchAll() -> [SpendingTransaction] {
        let descriptor = FetchDescriptor<SpendingTransaction>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func insert(_ tx: SpendingTransaction) { context.insert(tx) }
    func delete(_ tx: SpendingTransaction) { context.delete(tx) }
    func save() { try? context.save() }
}

final class SDCategoryRepository: CategoryRepository {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func fetchCustom() -> [CustomCategoryRecord] {
        let descriptor = FetchDescriptor<CustomCategoryRecord>(
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func insert(_ record: CustomCategoryRecord) { context.insert(record) }

    func delete(key: String) {
        let all = fetchCustom()
        if let r = all.first(where: { $0.key == key }) { context.delete(r) }
    }

    func save() { try? context.save() }
}

final class SDChatRepository: ChatRepository {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func fetchAll() -> [ChatMessage] {
        let descriptor = FetchDescriptor<ChatMessage>(sortBy: [SortDescriptor(\.createdAt, order: .forward)])
        return (try? context.fetch(descriptor)) ?? []
    }

    func insert(_ message: ChatMessage) { context.insert(message) }
    func delete(_ message: ChatMessage) { context.delete(message) }
    func save() { try? context.save() }
}
