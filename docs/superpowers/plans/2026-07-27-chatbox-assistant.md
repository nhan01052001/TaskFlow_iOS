# Chatbox Assistant Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a draggable floating chat bubble that lets the user ask about app features, quickly create tasks/spending entries via natural language (vi + en), and query today's tasks / spending totals — fully on-device, no networking.

**Architecture:** A pure-Swift rule-based NLU pipeline (`TextNormalizer → IntentMatcher → entity extractors → ChatIntentHandler → ChatViewModel`) sits alongside the existing SwiftData-backed `TaskViewModel`/`SpendingViewModel`. Chat history persists via a new `ChatMessage` SwiftData model + `ChatRepository`, following the app's existing repository-protocol pattern. UI is a draggable `ChatBubbleView` (mounted once in `ContentView`) that opens a `ChatView` full-screen cover.

**Tech Stack:** SwiftUI, SwiftData, XCTest (new `TaskFlowTests` logic-test target added via XcodeGen).

## Global Constraints

- iOS 17.0 deployment target, Swift 6.0 (`project.yml`).
- Fully on-device / no networking in this plan. A stub `isPremiumUser = false` flag is added to `ChatViewModel` as the seam for a future LLM-backed tier — do not wire any network call. See `docs/superpowers/specs/2026-07-27-chatbox-assistant-design.md`.
- `Task.category`/`Task.priority` and `SpendingTransaction.categoryRaw` always store canonical Vietnamese values (e.g. `"Công việc"`, `"Cao"`, `"Ăn uống"`) regardless of display language — matches `CategoryManager.builtIn` keys and `SpendingCategory` raw values. Chat-created records must use these same canonical keys.
- All user-facing strings go through `AppStrings` (`viStrings`/`enStrings` in `TaskFlow/Utils/AppStrings.swift`) and `LocalizationManager` — no hardcoded literal strings in views or handlers.
- Follow the existing repository pattern: protocol in `Repositories.swift`, SwiftData implementation in `SwiftDataRepositories.swift`, instantiated with a `ModelContext` in `TaskFlowApp.swift`.
- New files: pure logic under `TaskFlow/Chat/`, SwiftData model under `TaskFlow/Models/Chat/`, UI under `TaskFlow/Views/Chat/` and `TaskFlow/Components/`.
- Tests live in a new `TaskFlowTests` target (XCTest, logic-only, no host app) added via `project.yml` + `xcodegen generate`.

---

### Task 1: Add TaskFlowTests target

**Files:**
- Modify: `project.yml`
- Create: `TaskFlowTests/TaskFlowTestsPlaceholder.swift`

**Interfaces:**
- Produces: a `TaskFlowTests` XCTest bundle target that all later tasks add test files to. `@testable import TaskFlow` must work from it.

- [ ] **Step 1: Add the test target to `project.yml`**

Add `testTargets: [TaskFlowTests]` to the `TaskFlow` target's scheme, and add a new `TaskFlowTests` target:

```yaml
targets:
  TaskFlow:
    type: application
    platform: iOS
    sources:
      - TaskFlow
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.vnresource.taskflow
        INFOPLIST_FILE: TaskFlow/Resources/Info.plist
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: AccentColor
        CODE_SIGN_ENTITLEMENTS: TaskFlow/TaskFlow.entitlements
    dependencies:
      - target: TaskFlowWidget
    scheme:
      testTargets: [TaskFlowTests]

  TaskFlowTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - TaskFlowTests
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.vnresource.taskflow.tests
        SWIFT_VERSION: "6.0"
    dependencies:
      - target: TaskFlow
```

Leave the `TaskFlowWidget` target untouched.

- [ ] **Step 2: Create a placeholder test file**

```swift
import XCTest
@testable import TaskFlow

final class TaskFlowTestsPlaceholder: XCTestCase {
    func testPlaceholderPasses() {
        XCTAssertTrue(true)
    }
}
```

- [ ] **Step 3: Regenerate the Xcode project**

Run: `cd /Users/nguyenthanhnhan/Documents/TaskFlow_iOS && xcodegen generate`
Expected: completes without errors, `TaskFlow.xcodeproj` is regenerated.

- [ ] **Step 4: Run the test to verify the target works**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16'`
(If `iPhone 16` isn't installed, run `xcrun simctl list devices available` and substitute any available iPhone simulator name.)
Expected: `** TEST SUCCEEDED **`, `testPlaceholderPasses` passes.

- [ ] **Step 5: Commit**

```bash
git add project.yml TaskFlowTests TaskFlow.xcodeproj
git commit -m "Add TaskFlowTests logic-test target"
```

---

### Task 2: TextNormalizer

**Files:**
- Create: `TaskFlow/Chat/TextNormalizer.swift`
- Test: `TaskFlowTests/TextNormalizerTests.swift`

**Interfaces:**
- Produces: `TextNormalizer.normalize(_ text: String) -> String`, `TextNormalizer.foldingDiacritics(_ text: String) -> String`. Used by every extractor/matcher task below.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import TaskFlow

final class TextNormalizerTests: XCTestCase {
    func testNormalizeLowercasesAndTrims() {
        XCTAssertEqual(TextNormalizer.normalize("  Thêm Việc  "), "thêm việc")
    }

    func testFoldingDiacriticsStripsVietnameseAccents() {
        XCTAssertEqual(TextNormalizer.foldingDiacritics("thêm việc học bài"), "them viec hoc bai")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/TextNormalizerTests`
Expected: FAIL — `TextNormalizer` not found.

- [ ] **Step 3: Implement**

```swift
import Foundation

enum TextNormalizer {
    static func normalize(_ text: String) -> String {
        text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func foldingDiacritics(_ text: String) -> String {
        text.folding(options: .diacriticInsensitive, locale: Locale(identifier: "vi_VN"))
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/TextNormalizerTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add TaskFlow/Chat/TextNormalizer.swift TaskFlowTests/TextNormalizerTests.swift
git commit -m "Add TextNormalizer for chat NLU pipeline"
```

---

### Task 3: AmountExtractor

**Files:**
- Create: `TaskFlow/Chat/AmountExtractor.swift`
- Test: `TaskFlowTests/AmountExtractorTests.swift`

**Interfaces:**
- Consumes: `TextNormalizer.normalize`, `TextNormalizer.foldingDiacritics` (Task 2).
- Produces: `AmountExtractor.extract(from text: String) -> Double?`. Used by `ChatIntentHandler` (Task 9).

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import TaskFlow

final class AmountExtractorTests: XCTestCase {
    func testPlainDigits() {
        XCTAssertEqual(AmountExtractor.extract(from: "chi 50000 ăn sáng"), 50000)
    }

    func testDottedThousands() {
        XCTAssertEqual(AmountExtractor.extract(from: "chi 50.000 ăn sáng"), 50000)
    }

    func testKSuffix() {
        XCTAssertEqual(AmountExtractor.extract(from: "chi 50k ăn sáng"), 50000)
    }

    func testTrieuSuffix() {
        XCTAssertEqual(AmountExtractor.extract(from: "mua đồ hết 1.5tr"), 1_500_000)
    }

    func testDollarPrefix() {
        XCTAssertEqual(AmountExtractor.extract(from: "spent $50 on lunch"), 50)
    }

    func testNoAmountReturnsNil() {
        XCTAssertNil(AmountExtractor.extract(from: "hôm nay có việc gì"))
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/AmountExtractorTests`
Expected: FAIL — `AmountExtractor` not found.

- [ ] **Step 3: Implement**

```swift
import Foundation

enum AmountExtractor {
    static func extract(from text: String) -> Double? {
        let normalized = TextNormalizer.normalize(text)
        let folded = TextNormalizer.foldingDiacritics(normalized)
        guard let regex = try? NSRegularExpression(pattern: #"([0-9]+(?:[.,][0-9]+)?)\s*(k|tr|trieu|m)?"#) else {
            return nil
        }
        let nsText = folded as NSString
        guard let match = regex.firstMatch(in: folded, range: NSRange(location: 0, length: nsText.length)),
              let numberRange = Range(match.range(at: 1), in: folded) else {
            return nil
        }

        let rawNumber = String(folded[numberRange])
        var suffix = ""
        if match.range(at: 2).location != NSNotFound, let suffixRange = Range(match.range(at: 2), in: folded) {
            suffix = String(folded[suffixRange])
        }

        let value: Double
        if suffix.isEmpty {
            let digitsOnly = rawNumber.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: "")
            guard let parsed = Double(digitsOnly) else { return nil }
            value = parsed
        } else {
            let decimalForm = rawNumber.replacingOccurrences(of: ",", with: ".")
            guard let parsed = Double(decimalForm) else { return nil }
            let multiplier: Double = (suffix == "k") ? 1_000 : 1_000_000
            value = parsed * multiplier
        }
        return value > 0 ? value : nil
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/AmountExtractorTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add TaskFlow/Chat/AmountExtractor.swift TaskFlowTests/AmountExtractorTests.swift
git commit -m "Add AmountExtractor for chat spending parsing"
```

---

### Task 4: DateTimeExtractor

**Files:**
- Create: `TaskFlow/Chat/DateTimeExtractor.swift`
- Test: `TaskFlowTests/DateTimeExtractorTests.swift`

**Interfaces:**
- Consumes: `TextNormalizer` (Task 2).
- Produces: `struct ParsedDateTime { let date: Date; let timeStr: String }` and `DateTimeExtractor.extract(from text: String, referenceDate: Date = Date()) -> ParsedDateTime`. `timeStr` uses the app's existing `"HH:mm"` convention (see `AddTaskView.swift:245`) or `""` when no time is detected. Used by `ChatIntentHandler` (Task 9).

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import TaskFlow

final class DateTimeExtractorTests: XCTestCase {
    private let reference = Date.from(year: 2026, month: 7, day: 27)!

    func testDefaultsToToday() {
        let result = DateTimeExtractor.extract(from: "học bài", referenceDate: reference)
        XCTAssertTrue(result.date.isSameDay(as: reference))
        XCTAssertEqual(result.timeStr, "")
    }

    func testTomorrowKeyword() {
        let result = DateTimeExtractor.extract(from: "học bài ngày mai", referenceDate: reference)
        let expected = Calendar.current.date(byAdding: .day, value: 1, to: reference.startOfDay)!
        XCTAssertTrue(result.date.isSameDay(as: expected))
    }

    func testDayAfterTomorrowKeyword() {
        let result = DateTimeExtractor.extract(from: "học bài ngày mốt", referenceDate: reference)
        let expected = Calendar.current.date(byAdding: .day, value: 2, to: reference.startOfDay)!
        XCTAssertTrue(result.date.isSameDay(as: expected))
    }

    func testEnglishTomorrow() {
        let result = DateTimeExtractor.extract(from: "study tomorrow", referenceDate: reference)
        let expected = Calendar.current.date(byAdding: .day, value: 1, to: reference.startOfDay)!
        XCTAssertTrue(result.date.isSameDay(as: expected))
    }

    func testEveningTimeVietnamese() {
        let result = DateTimeExtractor.extract(from: "học bài lúc 8h tối", referenceDate: reference)
        XCTAssertEqual(result.timeStr, "20:00")
    }

    func testPMSuffixEnglish() {
        let result = DateTimeExtractor.extract(from: "study at 8pm", referenceDate: reference)
        XCTAssertEqual(result.timeStr, "20:00")
    }

    func test24HourColonFormat() {
        let result = DateTimeExtractor.extract(from: "họp lúc 20:30", referenceDate: reference)
        XCTAssertEqual(result.timeStr, "20:30")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/DateTimeExtractorTests`
Expected: FAIL — `DateTimeExtractor` not found.

- [ ] **Step 3: Implement**

```swift
import Foundation

struct ParsedDateTime {
    let date: Date
    let timeStr: String
}

enum DateTimeExtractor {
    static func extract(from text: String, referenceDate: Date = Date()) -> ParsedDateTime {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(text))
        let cal = Calendar.current
        var date = cal.startOfDay(for: referenceDate)

        if folded.contains("ngay mot") || folded.contains("day after tomorrow") {
            date = cal.date(byAdding: .day, value: 2, to: date) ?? date
        } else if folded.contains("mai") || folded.contains("tomorrow") {
            date = cal.date(byAdding: .day, value: 1, to: date) ?? date
        }

        return ParsedDateTime(date: date, timeStr: extractTimeStr(from: folded))
    }

    private static func extractTimeStr(from foldedText: String) -> String {
        guard let regex = try? NSRegularExpression(
            pattern: #"(\d{1,2})(?:[:h](\d{2}))?\s*(gio)?\s*(sang|trua|chieu|toi|am|pm)?"#
        ) else { return "" }

        let nsText = foldedText as NSString
        let matches = regex.matches(in: foldedText, range: NSRange(location: 0, length: nsText.length))
        for match in matches {
            guard let hourRange = Range(match.range(at: 1), in: foldedText),
                  var hour = Int(foldedText[hourRange]), hour >= 0, hour <= 23 else { continue }

            var minute = 0
            if match.range(at: 2).location != NSNotFound, let minuteRange = Range(match.range(at: 2), in: foldedText) {
                minute = Int(foldedText[minuteRange]) ?? 0
            }

            var period = ""
            if match.range(at: 4).location != NSNotFound, let periodRange = Range(match.range(at: 4), in: foldedText) {
                period = String(foldedText[periodRange])
            }

            if ["chieu", "toi", "pm"].contains(period), hour < 12 {
                hour += 12
            }
            guard hour <= 23 else { continue }
            return String(format: "%02d:%02d", hour, minute)
        }
        return ""
    }
}
```

Note: `"ngay mot"` (folded "ngày mốt") is matched with the `"ngay mot"` two-word phrase rather than bare `"mot"`, since bare `"mot"` collides with the very common Vietnamese number word "một" (one) and would misfire. Bare `"mai"` has the same theoretical risk (colliding with a title containing the word "mai") but is accepted for v1 as documented in the design spec.

- [ ] **Step 4: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/DateTimeExtractorTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add TaskFlow/Chat/DateTimeExtractor.swift TaskFlowTests/DateTimeExtractorTests.swift
git commit -m "Add DateTimeExtractor for chat task-date parsing"
```

---

### Task 5: CategoryMatcher + category alias data

**Files:**
- Create: `TaskFlow/Chat/CategoryMatcher.swift`
- Create: `TaskFlow/Chat/ChatCategoryData.swift`
- Test: `TaskFlowTests/CategoryMatcherTests.swift`

**Interfaces:**
- Consumes: `TextNormalizer` (Task 2), `SpendingCategory` (`TaskFlow/Models/Spending/SpendingModel.swift`).
- Produces: `struct CategoryAlias { let canonicalKey: String; let keywords: [String] }`, `CategoryMatcher.match(text:in:default:) -> String`, `ChatCategoryData.taskCategoryAliases: [CategoryAlias]`, `ChatCategoryData.spendingCategoryAliases: [CategoryAlias]`. Used by `ChatIntentHandler` (Task 9).

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import TaskFlow

final class CategoryMatcherTests: XCTestCase {
    func testMatchesTaskCategoryVietnamese() {
        let result = CategoryMatcher.match(text: "thêm việc học bài", in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        XCTAssertEqual(result, "Học tập")
    }

    func testMatchesTaskCategoryEnglish() {
        let result = CategoryMatcher.match(text: "add task study tomorrow", in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        XCTAssertEqual(result, "Học tập")
    }

    func testFallsBackToDefaultTaskCategory() {
        let result = CategoryMatcher.match(text: "thêm việc gọi điện cho khách", in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        XCTAssertEqual(result, "Công việc")
    }

    func testMatchesSpendingCategoryFood() {
        let result = CategoryMatcher.match(text: "chi 50k ăn sáng", in: ChatCategoryData.spendingCategoryAliases, default: SpendingCategory.other.rawValue)
        XCTAssertEqual(result, SpendingCategory.food.rawValue)
    }

    func testMatchesSpendingCategoryTransportEnglish() {
        let result = CategoryMatcher.match(text: "spent 50k on grab", in: ChatCategoryData.spendingCategoryAliases, default: SpendingCategory.other.rawValue)
        XCTAssertEqual(result, SpendingCategory.transport.rawValue)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/CategoryMatcherTests`
Expected: FAIL — types not found.

- [ ] **Step 3: Implement `CategoryMatcher.swift`**

```swift
import Foundation

struct CategoryAlias {
    let canonicalKey: String
    let keywords: [String]
}

enum CategoryMatcher {
    static func match(text: String, in aliases: [CategoryAlias], default defaultKey: String) -> String {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(text))
        for alias in aliases {
            for keyword in alias.keywords {
                if folded.contains(TextNormalizer.foldingDiacritics(keyword)) {
                    return alias.canonicalKey
                }
            }
        }
        return defaultKey
    }
}
```

- [ ] **Step 4: Implement `ChatCategoryData.swift`**

```swift
import Foundation

enum ChatCategoryData {
    static let taskCategoryAliases: [CategoryAlias] = [
        CategoryAlias(canonicalKey: "Công việc", keywords: ["công việc", "work", "job"]),
        CategoryAlias(canonicalKey: "Cá nhân", keywords: ["cá nhân", "personal"]),
        CategoryAlias(canonicalKey: "Học tập", keywords: ["học tập", "học bài", "study", "school"]),
        CategoryAlias(canonicalKey: "Sức khoẻ", keywords: ["sức khoẻ", "sức khỏe", "health", "gym", "tập thể dục"]),
        CategoryAlias(canonicalKey: "Mua sắm", keywords: ["mua sắm", "shopping"]),
        CategoryAlias(canonicalKey: "Tài chính", keywords: ["tài chính", "finance"]),
        CategoryAlias(canonicalKey: "Khác", keywords: ["khác", "other"]),
    ]

    static let spendingCategoryAliases: [CategoryAlias] = [
        CategoryAlias(canonicalKey: SpendingCategory.food.rawValue, keywords: ["ăn uống", "ăn sáng", "ăn trưa", "ăn tối", "food", "breakfast", "lunch", "dinner"]),
        CategoryAlias(canonicalKey: SpendingCategory.transport.rawValue, keywords: ["di chuyển", "xăng", "taxi", "grab", "transport", "gas", "fuel"]),
        CategoryAlias(canonicalKey: SpendingCategory.bills.rawValue, keywords: ["hóa đơn", "hoá đơn", "điện nước", "bill", "bills"]),
        CategoryAlias(canonicalKey: SpendingCategory.shopping.rawValue, keywords: ["mua sắm", "shopping"]),
        CategoryAlias(canonicalKey: SpendingCategory.income.rawValue, keywords: ["thu nhập", "lương", "income", "salary"]),
        CategoryAlias(canonicalKey: SpendingCategory.other.rawValue, keywords: ["khác", "other"]),
    ]
}
```

- [ ] **Step 5: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/CategoryMatcherTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 6: Commit**

```bash
git add TaskFlow/Chat/CategoryMatcher.swift TaskFlow/Chat/ChatCategoryData.swift TaskFlowTests/CategoryMatcherTests.swift
git commit -m "Add CategoryMatcher and bilingual category alias tables"
```

---

### Task 6: Intent rules, FAQ data, and IntentMatcher

**Files:**
- Create: `TaskFlow/Chat/ChatIntent.swift`
- Create: `TaskFlow/Chat/ChatFAQData.swift`
- Create: `TaskFlow/Chat/IntentMatcher.swift`
- Test: `TaskFlowTests/IntentMatcherTests.swift`

**Interfaces:**
- Consumes: `TextNormalizer` (Task 2).
- Produces: `enum IntentKind { case createTask, createSpending, queryTasksToday, querySpending, faq, unknown }`, `struct MatchedIntent { let kind: IntentKind; let faqEntry: ChatFAQEntry? }`, `IntentMatcher.match(_ text: String) -> MatchedIntent`, `struct ChatFAQEntry { let keywords: [String]; let answerVi: String; let answerEn: String }`. Used by `ChatIntentHandler` (Task 9).

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import TaskFlow

final class IntentMatcherTests: XCTestCase {
    func testCreateTaskVietnamese() {
        XCTAssertEqual(IntentMatcher.match("thêm việc học bài lúc 8h tối mai").kind, .createTask)
    }

    func testCreateTaskEnglish() {
        XCTAssertEqual(IntentMatcher.match("add task study tomorrow 8pm").kind, .createTask)
    }

    func testCreateSpendingVietnamese() {
        XCTAssertEqual(IntentMatcher.match("chi 50k ăn sáng").kind, .createSpending)
    }

    func testCreateSpendingEnglish() {
        XCTAssertEqual(IntentMatcher.match("spent 50k on breakfast").kind, .createSpending)
    }

    func testQueryTasksToday() {
        XCTAssertEqual(IntentMatcher.match("hôm nay có việc gì").kind, .queryTasksToday)
    }

    func testQueryTasksTodayEnglish() {
        XCTAssertEqual(IntentMatcher.match("what's on today").kind, .queryTasksToday)
    }

    func testQuerySpendingDoesNotFalsePositiveAsCreateSpending() {
        XCTAssertEqual(IntentMatcher.match("tháng này tiêu gì nhiều nhất").kind, .querySpending)
    }

    func testQuerySpendingEnglish() {
        XCTAssertEqual(IntentMatcher.match("how much did i spend today").kind, .querySpending)
    }

    func testFAQMatch() {
        let result = IntentMatcher.match("làm sao để đổi ngôn ngữ")
        XCTAssertEqual(result.kind, .faq)
        XCTAssertNotNil(result.faqEntry)
    }

    func testUnknownFallback() {
        XCTAssertEqual(IntentMatcher.match("xyz random gibberish 123").kind, .unknown)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/IntentMatcherTests`
Expected: FAIL — types not found.

- [ ] **Step 3: Implement `ChatIntent.swift`**

```swift
import Foundation

enum IntentKind {
    case createTask, createSpending, queryTasksToday, querySpending, faq, unknown
}

struct MatchedIntent {
    let kind: IntentKind
    let faqEntry: ChatFAQEntry?
}

struct IntentRule {
    let kind: IntentKind
    let vi: [String]
    let en: [String]
}

enum ChatIntentRules {
    /// Order matters: interrogative "query" phrasing is checked before imperative
    /// "create" phrasing, because a query like "chi tiêu tháng này bao nhiêu" would
    /// otherwise falsely match the createSpending rule's "chi " keyword.
    static let orderedRules: [IntentRule] = [
        IntentRule(
            kind: .queryTasksToday,
            vi: ["có việc gì", "làm gì hôm nay", "việc hôm nay"],
            en: ["what's on today", "tasks today", "today's tasks", "what do i have today"]
        ),
        IntentRule(
            kind: .querySpending,
            vi: ["bao nhiêu", "nhiều nhất", "tiêu gì"],
            en: ["how much", "spending this", "most on"]
        ),
        IntentRule(
            kind: .createTask,
            vi: ["thêm việc", "thêm công việc", "tạo việc", "tạo công việc", "nhắc tôi"],
            en: ["add task", "create task", "remind me to"]
        ),
        IntentRule(
            kind: .createSpending,
            vi: ["chi ", "tiêu ", "mua ", "trả "],
            en: ["spent", "i paid", "bought"]
        ),
    ]
}
```

- [ ] **Step 4: Implement `ChatFAQData.swift`**

```swift
import Foundation

struct ChatFAQEntry {
    let keywords: [String]
    let answerVi: String
    let answerEn: String
}

enum ChatFAQData {
    static let entries: [ChatFAQEntry] = [
        ChatFAQEntry(
            keywords: ["đổi ngôn ngữ", "chuyển ngôn ngữ", "change language", "switch language"],
            answerVi: "Bạn vào tab Hồ sơ > Cài đặt > Ngôn ngữ để đổi giữa Tiếng Việt và English nhé.",
            answerEn: "Go to the Profile tab > Settings > Language to switch between Vietnamese and English."
        ),
        ChatFAQEntry(
            keywords: ["chế độ tối", "dark mode"],
            answerVi: "Bạn vào tab Hồ sơ > Cài đặt và bật Chế độ tối nhé.",
            answerEn: "Go to the Profile tab > Settings and toggle Dark Mode."
        ),
        ChatFAQEntry(
            keywords: ["thông báo", "nhắc nhở", "notification", "reminder"],
            answerVi: "TaskFlow tự động nhắc bạn trước giờ làm việc theo thời gian bạn chọn trong Hồ sơ > Cài đặt > Nhắc nhở.",
            answerEn: "TaskFlow reminds you before a task's time based on the offset you set in Profile > Settings > Reminder."
        ),
        ChatFAQEntry(
            keywords: ["xuất dữ liệu", "sao lưu", "export", "backup"],
            answerVi: "Bạn vào tab Hồ sơ > Xuất công việc để lưu dữ liệu ra file JSON.",
            answerEn: "Go to the Profile tab > Export Tasks to save your data as a JSON file."
        ),
        ChatFAQEntry(
            keywords: ["danh mục", "category", "categories"],
            answerVi: "Bạn có thể thêm danh mục công việc riêng ở tab Hồ sơ > Quản lý danh mục.",
            answerEn: "You can add your own task categories from the Profile tab > Manage Categories."
        ),
    ]
}
```

- [ ] **Step 5: Implement `IntentMatcher.swift`**

```swift
import Foundation

enum IntentMatcher {
    static func match(_ text: String) -> MatchedIntent {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(text))

        for rule in ChatIntentRules.orderedRules {
            for phrase in rule.vi + rule.en {
                if folded.contains(TextNormalizer.foldingDiacritics(phrase)) {
                    return MatchedIntent(kind: rule.kind, faqEntry: nil)
                }
            }
        }

        if let entry = ChatFAQData.entries.first(where: { entry in
            entry.keywords.contains { folded.contains(TextNormalizer.foldingDiacritics($0)) }
        }) {
            return MatchedIntent(kind: .faq, faqEntry: entry)
        }

        return MatchedIntent(kind: .unknown, faqEntry: nil)
    }
}
```

- [ ] **Step 6: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/IntentMatcherTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 7: Commit**

```bash
git add TaskFlow/Chat/ChatIntent.swift TaskFlow/Chat/ChatFAQData.swift TaskFlow/Chat/IntentMatcher.swift TaskFlowTests/IntentMatcherTests.swift
git commit -m "Add intent rule table, FAQ data, and IntentMatcher"
```

---

### Task 7: ChatMessage model + ChatRepository

**Files:**
- Create: `TaskFlow/Models/Chat/ChatMessage.swift`
- Modify: `TaskFlow/Repositories/Repositories.swift`
- Modify: `TaskFlow/Repositories/SwiftDataRepositories.swift`
- Test: `TaskFlowTests/ChatRepositoryTests.swift`

**Interfaces:**
- Produces: `@Model final class ChatMessage` with `id: UUID`, `text: String`, `isFromUser: Bool`, `createdAt: Date`, `actionType: String?`, `relatedEntityId: UUID?`; `protocol ChatRepository { fetchAll() -> [ChatMessage]; insert(_:); delete(_:); save() }`; `final class SDChatRepository: ChatRepository`. Used by `ChatViewModel` (Task 10) and `TaskFlowApp.swift` (Task 13).

- [ ] **Step 1: Write the failing test**

```swift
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
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatRepositoryTests`
Expected: FAIL — `ChatMessage`/`SDChatRepository` not found.

- [ ] **Step 3: Implement `ChatMessage.swift`**

```swift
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
```

- [ ] **Step 4: Add `ChatRepository` protocol to `Repositories.swift`**

Add this protocol after `CategoryRepository`:

```swift
protocol ChatRepository {
    func fetchAll() -> [ChatMessage]
    func insert(_ message: ChatMessage)
    func delete(_ message: ChatMessage)
    func save()
}
```

- [ ] **Step 5: Add `SDChatRepository` to `SwiftDataRepositories.swift`**

Add this class after `SDCategoryRepository`:

```swift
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
```

- [ ] **Step 6: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatRepositoryTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 7: Commit**

```bash
git add TaskFlow/Models/Chat/ChatMessage.swift TaskFlow/Repositories/Repositories.swift TaskFlow/Repositories/SwiftDataRepositories.swift TaskFlowTests/ChatRepositoryTests.swift
git commit -m "Add ChatMessage SwiftData model and ChatRepository"
```

---

### Task 8: Bilingual chat strings in AppStrings

**Files:**
- Modify: `TaskFlow/Utils/AppStrings.swift`

**Interfaces:**
- Produces: new `AppStrings` fields (see below), populated in both `viStrings` and `enStrings`. Consumed by `ChatIntentHandler` (Task 9) and chat views (Task 11).

**Important:** `AppStrings` has no custom initializer — it relies on Swift's synthesized memberwise init, which requires arguments in exactly the same order as the struct's stored properties are declared. The new fields below MUST be added as the last fields in the struct (right after `let greeting: @Sendable (String) -> String` at line 180, before the struct's closing `}`), and the corresponding values MUST be added as the last arguments in both `viStrings` and `enStrings` (right before each literal's closing `)`), in the same order as declared. Do not interleave them elsewhere.

- [ ] **Step 1: Add fields to the `AppStrings` struct**

Insert this block immediately after `let greeting: @Sendable (String) -> String` and before the struct's closing `}`:

```swift
    // Chat
    let chatTitle: String
    let chatInputPlaceholder: String
    let chatUndo: String
    let chatUndone: String
    let chatUnknownReply: String
    let chatAskTaskTitle: String
    let chatAskAmount: String
    let chatTaskCreated: @Sendable (String, String) -> String
    let chatSpendingCreated: @Sendable (String, String) -> String
    let chatTodayTasksEmpty: String
    let chatTodayTasksHeader: @Sendable (Int) -> String
    let chatSpendingSummary: @Sendable (String, String) -> String
    let chatSpendingTopCategory: @Sendable (String, String) -> String
    let periodToday: String
    let periodWeek: String
    let periodMonth: String
```

- [ ] **Step 2: Populate `viStrings`**

Insert these as the last arguments of the `viStrings` literal, immediately after its `greeting: { ... }` argument and right before its closing `)`:

```swift
    chatTitle: "Trợ lý TaskFlow",
    chatInputPlaceholder: "Nhắn gì đó...",
    chatUndo: "Hoàn tác",
    chatUndone: "Đã hoàn tác.",
    chatUnknownReply: "Xin lỗi, mình chưa hiểu câu này. Bạn có thể thử: \"thêm việc...\", \"chi ...\", \"hôm nay có việc gì\".",
    chatAskTaskTitle: "Bạn muốn thêm công việc gì?",
    chatAskAmount: "Bạn đã chi bao nhiêu tiền?",
    chatTaskCreated: { title, when in "Đã thêm việc: \(title) (\(when))" },
    chatSpendingCreated: { amount, category in "Đã ghi chi tiêu: \(amount) - \(category)" },
    chatTodayTasksEmpty: "Hôm nay bạn chưa có công việc nào.",
    chatTodayTasksHeader: { count in "Hôm nay bạn có \(count) công việc:" },
    chatSpendingSummary: { period, total in "\(period): bạn đã chi \(total)" },
    chatSpendingTopCategory: { category, amount in "Chi nhiều nhất cho: \(category) (\(amount))" },
    periodToday: "Hôm nay",
    periodWeek: "Tuần này",
    periodMonth: "Tháng này",
```

- [ ] **Step 3: Populate `enStrings`**

Insert these as the last arguments of the `enStrings` literal, immediately after its `greeting: { ... }` argument and right before its closing `)`:

```swift
    chatTitle: "TaskFlow Assistant",
    chatInputPlaceholder: "Type something...",
    chatUndo: "Undo",
    chatUndone: "Undone.",
    chatUnknownReply: "Sorry, I didn't understand that. Try: \"add task...\", \"spent...\", \"what's on today\".",
    chatAskTaskTitle: "What task would you like to add?",
    chatAskAmount: "How much did you spend?",
    chatTaskCreated: { title, when in "Added task: \(title) (\(when))" },
    chatSpendingCreated: { amount, category in "Logged spending: \(amount) - \(category)" },
    chatTodayTasksEmpty: "You have no tasks today.",
    chatTodayTasksHeader: { count in "You have \(count) task(s) today:" },
    chatSpendingSummary: { period, total in "\(period): you've spent \(total)" },
    chatSpendingTopCategory: { category, amount in "Most spent on: \(category) (\(amount))" },
    periodToday: "Today",
    periodWeek: "This week",
    periodMonth: "This month",
```

- [ ] **Step 4: Build to verify it compiles**

Run: `xcodebuild build -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** BUILD SUCCEEDED **` (a missing field in either `viStrings` or `enStrings` fails the build immediately since `AppStrings`'s memberwise init requires every field).

- [ ] **Step 5: Commit**

```bash
git add TaskFlow/Utils/AppStrings.swift
git commit -m "Add bilingual chat strings to AppStrings"
```

---

### Task 9: quickAddTask on TaskViewModel + ChatIntentHandler

**Files:**
- Modify: `TaskFlow/ViewModels/TaskViewModel.swift`
- Create: `TaskFlow/Chat/ChatTitleCleaner.swift`
- Create: `TaskFlow/Chat/ChatIntentHandler.swift`
- Test: `TaskFlowTests/ChatTitleCleanerTests.swift`
- Test: `TaskFlowTests/ChatIntentHandlerTests.swift`

**Interfaces:**
- Consumes: `AmountExtractor` (Task 3), `DateTimeExtractor` (Task 4), `CategoryMatcher`/`ChatCategoryData` (Task 5), `IntentMatcher`/`IntentKind`/`ChatFAQEntry` (Task 6), `AppStrings` (Task 8), `TaskViewModel`, `SpendingViewModel`.
- Produces: `TaskViewModel.quickAddTask(title:category:priority:dueDate:timeStr:notes:) -> Task`; `ChatTitleCleaner.clean(_ text: String) -> String`; `struct ChatBotReply { let text: String; let actionType: String?; let relatedEntityId: UUID? }`; `ChatIntentHandler.respond(to:taskViewModel:spendingViewModel:strings:language:) -> ChatBotReply`. Used by `ChatViewModel` (Task 10).

- [ ] **Step 1: Add `quickAddTask` to `TaskViewModel`**

Add this method to `TaskViewModel` (e.g. right after `saveTask()`):

```swift
    @discardableResult
    func quickAddTask(title: String, category: String, priority: String, dueDate: Date, timeStr: String, notes: String = "") -> Task {
        let task = Task(title: title, category: category, priority: priority, dueDate: dueDate.startOfDay, timeStr: timeStr, notes: notes)
        modelContext.insert(task)
        saveContext()
        NotificationHelper.shared.scheduleNotification(for: task, offsetMinutes: notificationOffset)
        fetchTasks()
        return task
    }
```

This is independent of `saveTask()`'s form-field state (`formTitle`, `formCategory`, ...) so it never disturbs an in-progress `AddTaskView` edit.

- [ ] **Step 2: Write the failing test for `ChatTitleCleaner`**

```swift
import XCTest
@testable import TaskFlow

final class ChatTitleCleanerTests: XCTestCase {
    func testStripsTriggerAndDateTimePhrases() {
        XCTAssertEqual(ChatTitleCleaner.clean("thêm việc học bài lúc 8h tối mai"), "học bài")
    }

    func testStripsEnglishTriggerAndDateTimePhrases() {
        XCTAssertEqual(ChatTitleCleaner.clean("add task study tomorrow 8pm"), "study")
    }

    func testLeavesPlainTitleUntouched() {
        XCTAssertEqual(ChatTitleCleaner.clean("thêm việc gọi điện cho khách"), "gọi điện cho khách")
    }
}
```

- [ ] **Step 3: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatTitleCleanerTests`
Expected: FAIL — `ChatTitleCleaner` not found.

- [ ] **Step 4: Implement `ChatTitleCleaner.swift`**

```swift
import Foundation

enum ChatTitleCleaner {
    private static let triggerPhrases = [
        "thêm công việc", "thêm việc", "tạo công việc", "tạo việc", "nhắc tôi",
        "add task", "create task", "remind me to",
    ]

    private static let dateTimePhrases = [
        "ngày mai", "ngày mốt", "hôm nay", "tomorrow", "today",
        "vào lúc", "lúc", "sáng", "trưa", "chiều", "tối", "mai", "mốt",
    ]

    static func clean(_ text: String) -> String {
        var result = text
        for phrase in triggerPhrases + dateTimePhrases {
            result = result.replacingOccurrences(of: phrase, with: " ", options: [.caseInsensitive])
        }
        result = result.replacingOccurrences(of: #"\d{1,2}[:h]\d{0,2}"#, with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",.")))
    }
}
```

- [ ] **Step 5: Run to verify `ChatTitleCleanerTests` passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatTitleCleanerTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 6: Write the failing test for `ChatIntentHandler`**

```swift
import XCTest
import SwiftData
@testable import TaskFlow

@MainActor
final class ChatIntentHandlerTests: XCTestCase {
    private func makeViewModels() throws -> (TaskViewModel, SpendingViewModel) {
        let container = try ModelContainer(
            for: Task.self, SpendingTransaction.self, CustomCategoryRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let taskVM = TaskViewModel(modelContext: context)
        let spendingVM = SpendingViewModel(repository: SDSpendingRepository(context: context))
        return (taskVM, spendingVM)
    }

    func testCreateTaskCreatesTaskWithCanonicalCategory() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "thêm việc học bài lúc 8h tối mai",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.actionType, "task_created")
        XCTAssertNotNil(reply.relatedEntityId)
        XCTAssertEqual(taskVM.allTasks.count, 1)
        XCTAssertEqual(taskVM.allTasks.first?.title, "học bài")
        XCTAssertEqual(taskVM.allTasks.first?.category, "Học tập")
        XCTAssertEqual(taskVM.allTasks.first?.timeStr, "20:00")
    }

    func testCreateSpendingCreatesNegativeAmountWithCanonicalCategory() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "chi 50k ăn sáng",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.actionType, "spending_created")
        XCTAssertEqual(spendingVM.transactions.count, 1)
        XCTAssertEqual(spendingVM.transactions.first?.amount, -50000)
        XCTAssertEqual(spendingVM.transactions.first?.category, .food)
    }

    func testQueryTasksTodayReportsEmptyWhenNoneExist() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "hôm nay có việc gì",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.text, LocalizationManager.shared.strings.chatTodayTasksEmpty)
        XCTAssertNil(reply.actionType)
    }

    func testFAQReturnsMatchedAnswer() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "làm sao để đổi ngôn ngữ",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertTrue(reply.text.contains("Ngôn ngữ"))
    }

    func testUnknownFallsBackToUnknownReply() throws {
        let (taskVM, spendingVM) = try makeViewModels()
        let reply = ChatIntentHandler.respond(
            to: "xyz random gibberish 123",
            taskViewModel: taskVM, spendingViewModel: spendingVM,
            strings: LocalizationManager.shared.strings, language: "vi"
        )
        XCTAssertEqual(reply.text, LocalizationManager.shared.strings.chatUnknownReply)
    }
}
```

- [ ] **Step 7: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatIntentHandlerTests`
Expected: FAIL — `ChatIntentHandler` not found.

- [ ] **Step 8: Implement `ChatIntentHandler.swift`**

```swift
import Foundation

struct ChatBotReply {
    let text: String
    let actionType: String?
    let relatedEntityId: UUID?

    init(text: String, actionType: String? = nil, relatedEntityId: UUID? = nil) {
        self.text = text
        self.actionType = actionType
        self.relatedEntityId = relatedEntityId
    }
}

@MainActor
enum ChatIntentHandler {
    static func respond(
        to input: String,
        taskViewModel: TaskViewModel,
        spendingViewModel: SpendingViewModel,
        strings: AppStrings,
        language: String
    ) -> ChatBotReply {
        let matched = IntentMatcher.match(input)
        switch matched.kind {
        case .createTask:
            return handleCreateTask(input: input, taskViewModel: taskViewModel, strings: strings)
        case .createSpending:
            return handleCreateSpending(input: input, spendingViewModel: spendingViewModel, strings: strings)
        case .queryTasksToday:
            return handleQueryTasksToday(taskViewModel: taskViewModel, strings: strings)
        case .querySpending:
            return handleQuerySpending(input: input, spendingViewModel: spendingViewModel, strings: strings)
        case .faq:
            guard let entry = matched.faqEntry else { return handleUnknown(strings: strings) }
            return ChatBotReply(text: language == "vi" ? entry.answerVi : entry.answerEn)
        case .unknown:
            return handleUnknown(strings: strings)
        }
    }

    private static func handleCreateTask(input: String, taskViewModel: TaskViewModel, strings: AppStrings) -> ChatBotReply {
        let title = ChatTitleCleaner.clean(input)
        guard !title.isEmpty else {
            return ChatBotReply(text: strings.chatAskTaskTitle)
        }
        let category = CategoryMatcher.match(text: input, in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        let parsed = DateTimeExtractor.extract(from: input)
        let task = taskViewModel.quickAddTask(
            title: title, category: category, priority: "Thấp",
            dueDate: parsed.date, timeStr: parsed.timeStr
        )
        let whenLabel = parsed.timeStr.isEmpty
            ? parsed.date.formatted(as: "dd/MM/yyyy")
            : "\(parsed.date.formatted(as: "dd/MM/yyyy")) \(parsed.timeStr)"
        return ChatBotReply(
            text: strings.chatTaskCreated(title, whenLabel),
            actionType: "task_created",
            relatedEntityId: task.id
        )
    }

    private static func handleCreateSpending(input: String, spendingViewModel: SpendingViewModel, strings: AppStrings) -> ChatBotReply {
        guard let amount = AmountExtractor.extract(from: input) else {
            return ChatBotReply(text: strings.chatAskAmount)
        }
        let category = CategoryMatcher.match(text: input, in: ChatCategoryData.spendingCategoryAliases, default: SpendingCategory.other.rawValue)
        let tx = SpendingTransaction(title: category, amount: -amount, categoryRaw: category)
        spendingViewModel.addTransaction(tx)
        return ChatBotReply(
            text: strings.chatSpendingCreated(amount.toCurrency(), category),
            actionType: "spending_created",
            relatedEntityId: tx.id
        )
    }

    private static func handleQueryTasksToday(taskViewModel: TaskViewModel, strings: AppStrings) -> ChatBotReply {
        let tasks = taskViewModel.todayTasks
        guard !tasks.isEmpty else {
            return ChatBotReply(text: strings.chatTodayTasksEmpty)
        }
        let lines = tasks.map { task -> String in
            let time = task.timeStr.isEmpty ? strings.noTime : task.timeStr
            return "• \(task.title) (\(time))"
        }.joined(separator: "\n")
        return ChatBotReply(text: "\(strings.chatTodayTasksHeader(tasks.count))\n\(lines)")
    }

    private static func handleQuerySpending(input: String, spendingViewModel: SpendingViewModel, strings: AppStrings) -> ChatBotReply {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(input))
        let period: String
        let total: Double
        if folded.contains("thang") || folded.contains("month") {
            period = strings.periodMonth
            total = spendingViewModel.totalThisMonth
        } else if folded.contains("tuan") || folded.contains("week") {
            period = strings.periodWeek
            total = spendingViewModel.totalThisWeek
        } else {
            period = strings.periodToday
            total = spendingViewModel.totalToday
        }

        var text = strings.chatSpendingSummary(period, total.toCurrency())
        if let top = topSpendingCategory(spendingViewModel: spendingViewModel, period: period, strings: strings) {
            text += "\n" + strings.chatSpendingTopCategory(top.category, top.amount.toCurrency())
        }
        return ChatBotReply(text: text)
    }

    private static func topSpendingCategory(
        spendingViewModel: SpendingViewModel, period: String, strings: AppStrings
    ) -> (category: String, amount: Double)? {
        let cal = Calendar.current
        let now = Date()
        let filtered: [SpendingTransaction]
        if period == strings.periodMonth {
            let comps = cal.dateComponents([.year, .month], from: now)
            filtered = spendingViewModel.transactions.filter {
                let c = cal.dateComponents([.year, .month], from: $0.date)
                return c.year == comps.year && c.month == comps.month && $0.isExpense
            }
        } else if period == strings.periodWeek {
            guard let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else { return nil }
            filtered = spendingViewModel.transactions.filter { $0.date >= weekStart && $0.isExpense }
        } else {
            let today = cal.startOfDay(for: now)
            filtered = spendingViewModel.transactions.filter { cal.startOfDay(for: $0.date) == today && $0.isExpense }
        }

        guard !filtered.isEmpty else { return nil }
        let grouped = Dictionary(grouping: filtered, by: { $0.category.rawValue })
            .mapValues { $0.reduce(0) { $0 + abs($1.amount) } }
        guard let best = grouped.max(by: { $0.value < $1.value }) else { return nil }
        return (best.key, best.value)
    }

    private static func handleUnknown(strings: AppStrings) -> ChatBotReply {
        ChatBotReply(text: strings.chatUnknownReply)
    }
}
```

- [ ] **Step 9: Run to verify `ChatIntentHandlerTests` passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatIntentHandlerTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 10: Commit**

```bash
git add TaskFlow/ViewModels/TaskViewModel.swift TaskFlow/Chat/ChatTitleCleaner.swift TaskFlow/Chat/ChatIntentHandler.swift TaskFlowTests/ChatTitleCleanerTests.swift TaskFlowTests/ChatIntentHandlerTests.swift
git commit -m "Add ChatIntentHandler wiring extractors/matcher into Task/Spending view models"
```

---

### Task 10: ChatViewModel

**Files:**
- Create: `TaskFlow/ViewModels/ChatViewModel.swift`
- Test: `TaskFlowTests/ChatViewModelTests.swift`

**Interfaces:**
- Consumes: `ChatRepository`/`ChatMessage` (Task 7), `ChatIntentHandler` (Task 9), `TaskViewModel`, `SpendingViewModel`, `LocalizationManager`.
- Produces: `@MainActor class ChatViewModel: ObservableObject` with `@Published messages: [ChatMessage]`, `@Published draftText: String`, `let isPremiumUser: Bool` (hardcoded `false`), `func sendDraft()`, `func send(_ text: String)`, `func undo(_ message: ChatMessage)`. Used by `ChatView` (Task 11) and `TaskFlowApp.swift`/`ContentView.swift` (Task 13).

- [ ] **Step 1: Write the failing test**

```swift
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

    func testIsPremiumUserDefaultsFalse() throws {
        let (chatVM, _, _) = try makeChatViewModel()
        XCTAssertFalse(chatVM.isPremiumUser)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatViewModelTests`
Expected: FAIL — `ChatViewModel` not found.

- [ ] **Step 3: Implement**

```swift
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
```

- [ ] **Step 4: Run to verify it passes**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:TaskFlowTests/ChatViewModelTests`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add TaskFlow/ViewModels/ChatViewModel.swift TaskFlowTests/ChatViewModelTests.swift
git commit -m "Add ChatViewModel orchestrating chat send/undo"
```

---

### Task 11: Chat UI (ChatMessageRow + ChatView)

**Files:**
- Create: `TaskFlow/Views/Chat/ChatMessageRow.swift`
- Create: `TaskFlow/Views/Chat/ChatView.swift`

**Interfaces:**
- Consumes: `ChatMessage` (Task 7), `ChatViewModel` (Task 10), `AppStrings`/`LocalizationManager`.
- Produces: `struct ChatMessageRow: View`, `struct ChatView: View`. Used by `ContentView.swift` (Task 13).

No automated test — this is presentation-only SwiftUI code; verified manually in Task 14.

- [ ] **Step 1: Implement `ChatMessageRow.swift`**

```swift
import SwiftUI

struct ChatMessageRow: View {
    let message: ChatMessage
    let strings: AppStrings
    let onUndo: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack {
            if message.isFromUser { Spacer(minLength: 40) }

            VStack(alignment: message.isFromUser ? .trailing : .leading, spacing: 6) {
                Text(message.text)
                    .font(.system(size: 15))
                    .foregroundStyle(message.isFromUser ? Color.white : (colorScheme == .dark ? .white : Color.tfOnSurface))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(message.isFromUser ? Color.tfPrimaryContainer : (colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant))
                    )

                if message.actionType != nil, message.relatedEntityId != nil {
                    Button(action: onUndo) {
                        Text(strings.chatUndo)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.tfError)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !message.isFromUser { Spacer(minLength: 40) }
        }
    }
}
```

- [ ] **Step 2: Implement `ChatView.swift`**

```swift
import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.dismiss) private var dismiss
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(viewModel.messages) { message in
                                ChatMessageRow(
                                    message: message,
                                    strings: localization.strings,
                                    onUndo: { viewModel.undo(message) }
                                )
                                .id(message.id)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: viewModel.messages.count) { _, _ in
                        if let last = viewModel.messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                Divider()

                HStack(spacing: 10) {
                    TextField(localization.strings.chatInputPlaceholder, text: $viewModel.draftText)
                        .focused($inputFocused)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        viewModel.sendDraft()
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }
                    .disabled(viewModel.draftText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(12)
            }
            .navigationTitle(localization.strings.chatTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(localization.strings.cancel) { dismiss() }
                }
            }
        }
    }
}
```

- [ ] **Step 3: Build to verify it compiles**

Run: `xcodebuild build -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 4: Commit**

```bash
git add TaskFlow/Views/Chat/ChatMessageRow.swift TaskFlow/Views/Chat/ChatView.swift
git commit -m "Add ChatMessageRow and ChatView UI"
```

---

### Task 12: Draggable ChatBubbleView

**Files:**
- Create: `TaskFlow/Components/ChatBubbleView.swift`

**Interfaces:**
- Produces: `struct ChatBubbleView: View` taking `@Binding var showChat: Bool`. Position persisted to `UserDefaults` under `"chat_bubble_position"`. Used by `ContentView.swift` (Task 13).

No automated test — drag/tap gestures are verified manually in Task 14.

- [ ] **Step 1: Implement**

```swift
import SwiftUI

struct ChatBubbleView: View {
    @Binding var showChat: Bool
    @State private var position: CGPoint
    @GestureState private var dragOffset: CGSize = .zero

    private static let positionKey = "chat_bubble_position"
    private static let bounds = UIScreen.main.bounds

    init(showChat: Binding<Bool>) {
        self._showChat = showChat
        if let data = UserDefaults.standard.data(forKey: Self.positionKey),
           let point = try? JSONDecoder().decode(CGPoint.self, from: data) {
            self._position = State(initialValue: point)
        } else {
            self._position = State(initialValue: CGPoint(x: Self.bounds.width - 40, y: Self.bounds.height - 200))
        }
    }

    var body: some View {
        Circle()
            .fill(Color.tfPrimaryContainer)
            .frame(width: 56, height: 56)
            .shadow(color: Color.tfPrimaryContainer.opacity(0.45), radius: 10, x: 0, y: 5)
            .overlay(
                Image(systemName: "message.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(.white)
            )
            .position(x: position.x + dragOffset.width, y: position.y + dragOffset.height)
            .gesture(
                DragGesture()
                    .updating($dragOffset) { value, state, _ in
                        state = value.translation
                    }
                    .onEnded { value in
                        var newPosition = CGPoint(
                            x: position.x + value.translation.width,
                            y: position.y + value.translation.height
                        )
                        newPosition.x = min(max(newPosition.x, 28), Self.bounds.width - 28)
                        newPosition.y = min(max(newPosition.y, 28), Self.bounds.height - 28)
                        position = newPosition
                        if let data = try? JSONEncoder().encode(newPosition) {
                            UserDefaults.standard.set(data, forKey: Self.positionKey)
                        }
                    }
            )
            .onTapGesture {
                showChat = true
            }
    }
}
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild build -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 3: Commit**

```bash
git add TaskFlow/Components/ChatBubbleView.swift
git commit -m "Add draggable ChatBubbleView"
```

---

### Task 13: Wire the chatbox into the app

**Files:**
- Modify: `TaskFlow/App/TaskFlowApp.swift`
- Modify: `TaskFlow/App/ContentView.swift`

**Interfaces:**
- Consumes: `ChatMessage` (Task 7), `SDChatRepository` (Task 7), `ChatViewModel` (Task 10), `ChatView` (Task 11), `ChatBubbleView` (Task 12).
- Produces: a fully wired chat feature reachable from any tab.

- [ ] **Step 1: Register `ChatMessage` in the model container**

In `TaskFlowApp.swift`, change:

```swift
        .modelContainer(for: [Task.self, SpendingTransaction.self, CustomCategoryRecord.self])
```

to:

```swift
        .modelContainer(for: [Task.self, SpendingTransaction.self, CustomCategoryRecord.self, ChatMessage.self])
```

- [ ] **Step 2: Instantiate `ChatViewModel` in `AppRootView`**

Replace `AppRootView` in `TaskFlowApp.swift` with:

```swift
struct AppRootView: View {
    @StateObject private var viewModel: TaskViewModel
    @StateObject private var spendingViewModel: SpendingViewModel
    @StateObject private var chatViewModel: ChatViewModel
    @EnvironmentObject var localization: LocalizationManager

    init(modelContext: ModelContext) {
        let taskVM = TaskViewModel(modelContext: modelContext)
        let spendingVM = SpendingViewModel(repository: SDSpendingRepository(context: modelContext))
        _viewModel = StateObject(wrappedValue: taskVM)
        _spendingViewModel = StateObject(wrappedValue: spendingVM)
        _chatViewModel = StateObject(wrappedValue: ChatViewModel(
            repository: SDChatRepository(context: modelContext),
            taskViewModel: taskVM,
            spendingViewModel: spendingVM,
            localization: LocalizationManager.shared
        ))
    }

    var body: some View {
        ContentView(viewModel: viewModel)
            .preferredColorScheme(viewModel.isDarkMode ? .dark : .light)
            .environmentObject(viewModel)
            .environmentObject(spendingViewModel)
            .environmentObject(chatViewModel)
    }
}
```

- [ ] **Step 3: Mount `ChatBubbleView` and `ChatView` in `ContentView`**

In `ContentView.swift`, add these properties alongside the existing `@State`/`@EnvironmentObject` declarations:

```swift
    @EnvironmentObject var chatViewModel: ChatViewModel
    @State private var showChat = false
```

In `mainTabView`'s `ZStack`, add `ChatBubbleView` right after the `GlobalFAB(...)` block:

```swift
            GlobalFAB(
                showAddTask: $showAddTask,
                showAddSpending: $showAddSpending,
                taskViewModel: viewModel
            )

            ChatBubbleView(showChat: $showChat)
```

After the existing `.sheet(isPresented: $showNotifications) { ... }` modifier, add:

```swift
        .fullScreenCover(isPresented: $showChat) {
            ChatView(viewModel: chatViewModel)
        }
```

- [ ] **Step 4: Build to verify it compiles**

Run: `xcodebuild build -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 5: Run the full test suite**

Run: `xcodebuild test -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** TEST SUCCEEDED **`, all chat tests from Tasks 2–10 pass.

- [ ] **Step 6: Commit**

```bash
git add TaskFlow/App/TaskFlowApp.swift TaskFlow/App/ContentView.swift
git commit -m "Wire ChatBubbleView and ChatView into the app"
```

---

### Task 14: Manual end-to-end verification

**Files:** none (verification only).

- [ ] **Step 1: Launch the app in the simulator**

Run: `xcodebuild -project TaskFlow.xcodeproj -scheme TaskFlow -destination 'platform=iOS Simulator,name=iPhone 16' build` then install/launch via Xcode or `xcrun simctl` on the built `.app`.

- [ ] **Step 2: Verify the bubble**

Drag the chat bubble to a different corner of the screen, relaunch the app, and confirm it reopens at the dragged position (position persistence via `UserDefaults`).

- [ ] **Step 3: Exercise each intent**

Tap the bubble to open the chat and send each of these, confirming the expected result in the app's other tabs:
- `"thêm việc học bài lúc 8h tối mai"` → check the Tasks tab shows "học bài" tomorrow at 20:00 in category "Học tập".
- `"chi 50k ăn sáng"` → check the Spending tab shows a new -50.000đ "Ăn uống" entry.
- `"hôm nay có việc gì"` → bot lists today's tasks (or the empty-state message).
- `"tháng này tiêu gì nhiều nhất"` → bot reports this month's total and top category.
- `"làm sao để đổi ngôn ngữ"` → bot returns the FAQ answer about the Profile > Settings > Language path.
- Tap "Hoàn tác" on a task/spending confirmation message → confirm the created record disappears from its tab.
- Repeat the task-creation and spending-creation phrases in English (`"add task study tomorrow 8pm"`, `"spent 50k on breakfast"`) with the app's language toggled to English (Profile > Settings > Language) and confirm they still work and the bot replies in English.

- [ ] **Step 4: Report results**

Note any phrase that didn't parse as expected — if it's a matcher/extractor false negative within this plan's documented v1 heuristics (see Task 4's note on `"mai"`/`"mốt"` collisions), file it as a known limitation rather than blocking; if it's a genuine bug (crash, wrong data written), fix it before considering the feature complete.
