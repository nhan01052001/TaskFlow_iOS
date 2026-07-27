# Chatbox Assistant — Design Spec

Date: 2026-07-27

## Goal

Add an in-app chat assistant that lets the user:
1. Ask Q&A about app features ("làm sao để đổi ngôn ngữ" / "how do I switch language").
2. Quickly create a task via natural language ("thêm việc học bài lúc 8h tối mai").
3. Quickly create a spending entry via natural language ("chi 50k ăn sáng").
4. Ask about today's tasks ("hôm nay có việc gì").
5. Ask about spending info, aggregated by time range and category ("tháng này tiêu gì nhiều nhất").

Supports both Vietnamese and English input/output, matching the app's existing vi/en toggle.

## Scope decision: no real subscription system yet

The app currently has no StoreKit / IAP / premium-status infrastructure. Building a real
paid-tier system is a separate, independently-scoped project. For this feature we only add a
stub `isPremiumUser` flag (hardcoded `false`), giving the pipeline a seam to later swap in an
LLM-backed intent handler for premium users without touching the rest of the app. The actual
subscription/payment system is deferred to a future spec.

## Processing model

Rule-based, fully on-device (matches the app's fully-offline architecture — no networking layer
exists today). No API keys, no network dependency, instant responses.

```
User input (String)
   → TextNormalizer (lowercase, trim, diacritic-tolerant compare helper)
   → IntentMatcher (declarative [IntentRule] table, vi+en patterns → best-match Intent)
   → Entity extraction (per-intent, reusable extractors):
        - DateTimeExtractor  → "ngày mai 8h tối" / "tomorrow at 8pm" → Date + time string
        - AmountExtractor    → "50k" / "50000" / "$50" → Double
        - CategoryMatcher    → matches against CategoryManager.shared.all → canonical Vietnamese key
   → IntentHandler (one per intent; calls into TaskViewModel / SpendingViewModel / static FAQ data)
   → ResponseFormatter (bilingual, via LocalizationManager.strings pattern)
   → ChatMessage(s) persisted + appended to UI
```

Rationale for this shape over alternatives considered:
- A single monolithic keyword switch was rejected — unmaintainable as intents grow.
- Apple's `NaturalLanguage` framework tokenizer was rejected as overkill for a narrow,
  phrase-driven command set with bilingual edge cases.
- The declarative rule-table + reusable extractor pipeline keeps each unit small, independently
  testable, and lets new intents be added as table rows instead of new branches in a big switch.
  It also gives the future LLM fallback a natural seam: just another intent-rule "catch-all".

## Data model

New SwiftData model, following the existing `Task`/`SpendingTransaction` pattern:

```swift
@Model
final class ChatMessage {
    @Attribute(.unique) var id: UUID
    var text: String
    var isFromUser: Bool
    var createdAt: Date
    var actionType: String?    // e.g. "task_created", "spending_created" — nil for plain Q&A
    var relatedEntityId: UUID? // id of the Task/SpendingTransaction this message created, for Undo
}
```

Persisted via a new `ChatRepository` protocol (mirrors `TaskRepository`/`SpendingRepository` in
`Repositories.swift`) with a `SwiftDataChatRepository` implementation in
`SwiftDataRepositories.swift`. Chat history persists across app launches.

## Supported intents (v1)

| Intent | Example (vi/en) | Handler |
|---|---|---|
| `faq` | "làm sao để đổi ngôn ngữ" / "how do I change language" | Static keyed FAQ table (`ChatFAQData.swift`) → canned bilingual answer |
| `create_task` | "thêm việc học bài lúc 8h tối mai" / "add task study tomorrow 8pm" | Extract title/date/time/category/priority → create `Task` immediately via `TaskViewModel` → confirmation + Undo |
| `create_spending` | "chi 50k ăn sáng" / "spent 50k on breakfast" | Extract amount/category/note → create `SpendingTransaction` immediately via `SpendingViewModel` → confirmation + Undo |
| `query_tasks_today` | "hôm nay có việc gì" / "what's on today" | Filter `TaskViewModel.allTasks` by today, summarize count + list |
| `query_spending` | "tháng này tiêu gì nhiều nhất" / "how much did I spend today" | Reuses `SpendingViewModel` aggregation logic (day/week/month totals + by-category breakdown) |
| `unknown` | anything unmatched | Apology message + suggestion chips |

Creation intents act immediately (no confirm-before-save step) and offer an inline "Hoàn tác"
(Undo) button on the resulting chat message, using `relatedEntityId` to delete the just-created
record via the existing `deleteTask`/`deleteTransaction` methods.

## UI — floating draggable chat bubble

- `ChatBubbleView`: a circular floating button (visual weight similar to `GlobalFAB`'s 56pt
  circle), mounted once at the `ContentView.mainTabView` ZStack level so it floats over all tabs.
- Draggable via `DragGesture` updating `@State var bubblePosition: CGPoint`, clamped to screen
  bounds; position persisted to `UserDefaults` so it stays put between launches.
- Tap (not drag) opens `ChatView` as a full-screen cover: message list (bubbles left/right by
  `isFromUser`), text input bar at bottom, backed by `ChatRepository`.
- No unread-badge / proactive-tip behavior in v1 — out of scope.

## FAQ content

Static `ChatFAQData.swift`: array of `(keywords: [String], answerVi: String, answerEn: String)`
covering core features (thêm việc, chi tiêu, đổi ngôn ngữ, dark mode, thông báo, xuất/nhập dữ
liệu, danh mục). Feeds the `IntentMatcher` as just another rule source for the `faq` intent.

## Error handling

- Extraction failure (e.g. "thêm việc" with no title) → assistant asks a clarifying follow-up in
  the same thread rather than failing silently ("Bạn muốn thêm công việc gì?").
- Ambiguous category/date → fall back to the same defaults `Task`/`SpendingTransaction` already
  use, and state the guess in the confirmation message so Undo is easy to reach for.
- All parsing is optional-returning; no force-unwraps, no crashes on malformed input.

## Testing

- Unit tests for `DateTimeExtractor`, `AmountExtractor`, `CategoryMatcher`, and `IntentMatcher`
  against a table of vi/en sample phrases with expected outputs — pure logic, no UI/SwiftData
  dependency, highest-value test surface.
- Manual simulator pass for bubble drag/tap UX and the create+undo flow end-to-end.

## Explicitly out of scope (this spec)

- Real subscription/StoreKit/payment system (deferred — see "Scope decision" above).
- LLM API integration for premium users (the pipeline leaves a seam for this later).
- Proactive tips / unread badges on the chat bubble.
- English-language FAQ content beyond the same set already covered in Vietnamese (same coverage,
  just bilingual answers — no additional English-only FAQ topics).
