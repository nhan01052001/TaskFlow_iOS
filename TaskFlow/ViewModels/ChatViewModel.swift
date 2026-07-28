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

    /// User-facing on/off switch for automatically reading every bot reply
    /// aloud as it arrives (on top of the manual per-message "Đọc câu trả
    /// lời" button, which still works regardless of this setting).
    /// Persisted across launches.
    @Published var isAutoReadEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isAutoReadEnabled, forKey: Self.autoReadEnabledDefaultsKey)
            if !isAutoReadEnabled { SpeechSynthesizer.shared.stop() }
        }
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
    private static let autoReadEnabledDefaultsKey = "chat.isAutoReadEnabled"

    /// The task most recently created or edited via chat this session, so a
    /// bare follow-up like "thêm độ ưu tiên cao nhé" (no task name) can be
    /// resolved without the user having to repeat which task they mean.
    /// Deliberately in-memory only — resets when the app relaunches.
    private var lastTouchedTaskId: UUID?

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
        self.isAutoReadEnabled = UserDefaults.standard.object(forKey: Self.autoReadEnabledDefaultsKey) as? Bool ?? false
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

    /// Explicit manual escape hatch: a message starting with "AI:" always
    /// goes straight to the networked AI (with full data context attached,
    /// same as `.advice`), bypassing local classification entirely — for
    /// when the user wants AI's take regardless of how the rule engine (or
    /// its AI fallback) would have classified the message.
    private static let forcedAIPrefix = "ai:"

    func send(_ text: String) {
        repository.insert(ChatMessage(text: text, isFromUser: true))
        repository.save()
        fetchMessages()
        isWaitingForReply = true

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix(Self.forcedAIPrefix) {
            let question = String(trimmed.dropFirst(Self.forcedAIPrefix.count)).trimmingCharacters(in: .whitespaces)
            guard canUseAI else {
                insertBotReply(ChatBotReply(text: localization.strings.chatAIForcedButUnavailable))
                return
            }
            _Concurrency.Task { await respondWithGemini(to: question, context: combinedDataSummary()) }
            return
        }

        route(IntentMatcher.match(text), text: text)
    }

    // AI architecture rule: Swift always owns arithmetic; AI only
    // explains/advises using numbers Swift already computed — it is never
    // asked to sum or count anything itself, and never sees raw
    // per-transaction/per-task records.
    //
    // - createTask / createSpending: always local. Gemini can only reply
    //   with text — it has no way to actually insert a record.
    // - queryTasksToday / querySpending ("bao nhiêu", "tổng chi tiêu"...):
    //   always local. These are exact-number lookups Swift already
    //   computes correctly; there is nothing for AI to add.
    // - advice ("phân tích", "tư vấn", "cách tiết kiệm"...): Swift computes
    //   a compact stats summary first, then — only if AI is enabled/online
    //   — sends that summary (never raw data) to Gemini for a
    //   natural-language explanation/recommendation. Falls back to the
    //   plain computed numbers if AI is unavailable.
    // - faq: local canned answer from the matched FAQ entry.
    // - unknown: the local rule engine couldn't classify the message at
    //   all. If AI is available, ask it to classify (still just a label —
    //   Swift still does all data work) and re-route through this same
    //   function; only if AI can't classify it either does it fall back to
    //   a free-form AI answer / local "I didn't understand" reply.
    private func route(_ matched: MatchedIntent, text: String) {
        switch matched.kind {
        case .createTask, .editTask, .createSpending, .queryTasksToday, .querySpending, .faq:
            let reply = ChatIntentHandler.respond(
                to: text, taskViewModel: taskViewModel, spendingViewModel: spendingViewModel,
                strings: localization.strings, language: localization.language,
                lastTouchedTaskId: lastTouchedTaskId
            )
            if matched.kind == .createTask || matched.kind == .editTask, let id = reply.relatedEntityId {
                lastTouchedTaskId = id
            }
            insertBotReply(reply)
        case .advice:
            if canUseAI {
                _Concurrency.Task { await self.respondWithGemini(to: text, context: self.combinedDataSummary()) }
            } else {
                insertBotReply(ChatIntentHandler.respond(
                    to: text, taskViewModel: taskViewModel, spendingViewModel: spendingViewModel,
                    strings: localization.strings, language: localization.language,
                    lastTouchedTaskId: lastTouchedTaskId
                ))
            }
        case .unknown:
            guard canUseAI else {
                insertBotReply(ChatBotReply(text: localization.strings.chatUnknownReply))
                return
            }
            _Concurrency.Task { await self.classifyThenRoute(text: text) }
        }
    }

    /// Local rules found nothing — ask AI for just the intent label (not an
    /// answer), then re-run the exact same local execution path as if that
    /// label had matched directly. Falls back to a free-form AI answer if
    /// AI can't classify it either (still "unknown").
    private func classifyThenRoute(text: String) async {
        let kind: IntentKind
        do {
            kind = Self.intentKind(fromAILabel: try await GeminiClient.classifyIntent(text))
        } catch {
            kind = .unknown
        }

        if kind == .unknown {
            await respondWithGemini(to: text, context: nil)
        } else {
            route(MatchedIntent(kind: kind, faqEntry: nil), text: text)
        }
    }

    private static func intentKind(fromAILabel label: String) -> IntentKind {
        switch label {
        case "create_task": return .createTask
        case "edit_task": return .editTask
        case "create_spending": return .createSpending
        case "query_tasks": return .queryTasksToday
        case "query_spending": return .querySpending
        case "advice": return .advice
        default: return .unknown
        }
    }

    private func combinedDataSummary() -> String {
        [
            ChatDataContext.spendingSummary(spendingViewModel: spendingViewModel),
            ChatDataContext.tasksSummary(taskViewModel: taskViewModel),
        ].joined(separator: "\n\n")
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
        if isAutoReadEnabled {
            SpeechSynthesizer.shared.speak(reply.text, language: localization.language)
        }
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
