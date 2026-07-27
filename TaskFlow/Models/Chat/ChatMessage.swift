import Foundation
import SwiftData

@Model
final class ChatMessage {
    @Attribute(.unique) var id: UUID
    var text: String
    var isFromUser: Bool
    var createdAt: Date
    var actionType: String?
    var relatedEntityId: UUID?

    init(
        id: UUID = UUID(),
        text: String,
        isFromUser: Bool,
        createdAt: Date = Date(),
        actionType: String? = nil,
        relatedEntityId: UUID? = nil
    ) {
        self.id = id
        self.text = text
        self.isFromUser = isFromUser
        self.createdAt = createdAt
        self.actionType = actionType
        self.relatedEntityId = relatedEntityId
    }
}
