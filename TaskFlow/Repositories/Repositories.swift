import Foundation

protocol TaskRepository {
    func insert(_ task: Task)
    func delete(_ task: Task)
    func save()
}

protocol SpendingRepository {
    func fetchAll() -> [SpendingTransaction]
    func insert(_ tx: SpendingTransaction)
    func delete(_ tx: SpendingTransaction)
    func save()
}

protocol CategoryRepository {
    func fetchCustom() -> [CustomCategoryRecord]
    func insert(_ record: CustomCategoryRecord)
    func delete(key: String)
    func save()
}

protocol ChatRepository {
    func fetchAll() -> [ChatMessage]
    func insert(_ message: ChatMessage)
    func delete(_ message: ChatMessage)
    func save()
}
