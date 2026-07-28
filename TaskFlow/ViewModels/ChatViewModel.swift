import Foundation
import SwiftUI

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var draftText: String = ""
    @Published var isWaitingForReply: Bool = false

    /// User-facing on/off switch for the networked AI fallback. Persisted
    /// across launches. Has no effect if no proxy is configured.
    @Published var isAIEnabled: Bool {
        didSet { UserDefaults.standard.set(isAIEnabled, forKey: Self.aiEnabledDefaultsKey) }
    }

    /// Stub for a future LLM-backed premium tier — see
    /// docs/superpowers/specs/2026-07-27-chatbox-assistant-design.md.
    /// Always false until a real subscription system exists.
    let isPremiumUser = false

    /// True only when the user has AI turned on, a proxy is configured, and
    /// the device currently has network connectivity — otherwise the chat
    /// stays fully on-device and unmatched questions get the local fallback.
    var canUseAI: Bool {
        isAIEnabled && GeminiClient.isConfigured && NetworkMonitor.shared.isConnected
    }

    private static let aiEnabledDefaultsKey = "chat.isAIEnabled"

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
        self.isAIEnabled = UserDefaults.standard.object(forKey: Self.aiEnabledDefaultsKey) as? Bool ?? true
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
        repository.save()
        fetchMessages()
        isWaitingForReply = true

        let matched = IntentMatcher.match(text)

        // Task/spending creation always stays local — Gemini can only reply
        // with text, it has no way to actually insert a record into the app,
        // so routing these to AI would silently "create" nothing. Everything
        // else (queries, FAQ, anything unmatched) prefers the networked AI
        // when it's enabled, configured, and the device is online, falling
        // back to the local rule-based reply otherwise.
        let isActionable = matched.kind == .createTask || matched.kind == .createSpending
        if canUseAI, !isActionable {
            // Ground the AI's answer in the user's real local data instead of
            // sending the bare question — e.g. "querySpending" without this
            // context makes Gemini answer with generic app-navigation advice
            // instead of actual numbers, since it has no other way to know
            // what the user spent.
            let context: String?
            switch matched.kind {
            case .querySpending:
                context = ChatDataContext.spendingContext(spendingViewModel: spendingViewModel)
            case .queryTasksToday:
                context = ChatDataContext.tasksContext(taskViewModel: taskViewModel)
            default:
                context = nil
            }
            _Concurrency.Task { await respondWithGemini(to: text, context: context) }
            return
        }

        let reply = ChatIntentHandler.respond(
            to: text,
            taskViewModel: taskViewModel,
            spendingViewModel: spendingViewModel,
            strings: localization.strings,
            language: localization.language
        )
        insertBotReply(reply)
    }

    private func respondWithGemini(to text: String, context: String?) async {
        do {
            let answer = try await GeminiClient.generateText(prompt: text, context: context)
            insertBotReply(ChatBotReply(text: answer))
        } catch {
            insertBotReply(ChatBotReply(text: localization.strings.chatUnknownReply))
        }
    }

    private func insertBotReply(_ reply: ChatBotReply) {
        repository.insert(ChatMessage(
            text: reply.text,
            isFromUser: false,
            actionType: reply.actionType,
            relatedEntityId: reply.relatedEntityId
        ))
        repository.save()
        isWaitingForReply = false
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
        // Clear the undo affordance on the message that was just undone so the
        // Undo button disappears and a second tap can't re-trigger the undo
        // (and insert a duplicate "Đã hoàn tác." notice) for an entity that no
        // longer exists.
        message.actionType = nil
        message.relatedEntityId = nil
        repository.insert(ChatMessage(text: localization.strings.chatUndone, isFromUser: false))
        repository.save()
        fetchMessages()
    }
}
