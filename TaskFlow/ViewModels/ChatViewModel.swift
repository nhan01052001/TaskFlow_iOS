import Foundation
import SwiftUI

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var draftText: String = ""

    /// Stub for a future LLM-backed premium tier — see
    /// docs/superpowers/specs/2026-07-27-chatbox-assistant-design.md.
    /// Always false until a real subscription system exists.
    let isPremiumUser = false

    private let repository: ChatRepository
    private let taskViewModel: TaskViewModel
    private let spendingViewModel: SpendingViewModel
    private let localization: LocalizationManager

    init(
        repository: ChatRepository,
        taskViewModel: TaskViewModel,
        spendingViewModel: SpendingViewModel,
        localization: LocalizationManager
    ) {
        self.repository = repository
        self.taskViewModel = taskViewModel
        self.spendingViewModel = spendingViewModel
        self.localization = localization
        fetchMessages()
    }

    func fetchMessages() {
        messages = repository.fetchAll()
    }

    func sendDraft() {
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draftText = ""
        send(text)
    }

    func send(_ text: String) {
        repository.insert(ChatMessage(text: text, isFromUser: true))

        let reply = ChatIntentHandler.respond(
            to: text,
            taskViewModel: taskViewModel,
            spendingViewModel: spendingViewModel,
            strings: localization.strings,
            language: localization.language
        )
        repository.insert(ChatMessage(
            text: reply.text,
            isFromUser: false,
            actionType: reply.actionType,
            relatedEntityId: reply.relatedEntityId
        ))
        repository.save()
        fetchMessages()
    }

    func undo(_ message: ChatMessage) {
        guard let entityId = message.relatedEntityId else { return }
        switch message.actionType {
        case "task_created":
            if let task = taskViewModel.allTasks.first(where: { $0.id == entityId }) {
                taskViewModel.deleteTask(task)
            }
        case "spending_created":
            if let tx = spendingViewModel.transactions.first(where: { $0.id == entityId }) {
                spendingViewModel.deleteTransaction(tx)
            }
        default:
            break
        }
        repository.insert(ChatMessage(text: localization.strings.chatUndone, isFromUser: false))
        repository.save()
        fetchMessages()
    }
}
