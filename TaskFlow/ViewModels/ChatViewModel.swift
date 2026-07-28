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

        // AI architecture rule: Swift always owns arithmetic; AI only
        // explains/advises using numbers Swift already computed — it is
        // never asked to sum or count anything itself, and never sees raw
        // per-transaction/per-task records.
        //
        // - createTask / createSpending: always local. Gemini can only
        //   reply with text — it has no way to actually insert a record.
        // - queryTasksToday / querySpending ("bao nhiêu", "tổng chi
        //   tiêu"...): always local. These are exact-number lookups Swift
        //   already computes correctly; there is nothing for AI to add.
        // - advice ("phân tích", "tư vấn", "cách tiết kiệm"...): Swift
        //   computes a compact stats summary first, then — only if AI is
        //   enabled/online — sends that summary (never raw data) to Gemini
        //   for a natural-language explanation/recommendation. Falls back
        //   to the plain computed numbers if AI is unavailable.
        // - faq / unknown: free-form AI when enabled (no data involved),
        //   local canned reply otherwise.
        switch matched.kind {
        case .createTask, .createSpending, .queryTasksToday, .querySpending:
            break // always local, handled below
        case .advice:
            let summary = [
                ChatDataContext.spendingSummary(spendingViewModel: spendingViewModel),
                ChatDataContext.tasksSummary(taskViewModel: taskViewModel),
            ].joined(separator: "\n\n")
            if canUseAI {
                _Concurrency.Task { await respondWithGemini(to: text, context: summary) }
                return
            }
        case .faq, .unknown:
            if canUseAI {
                _Concurrency.Task { await respondWithGemini(to: text, context: nil) }
                return
            }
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
