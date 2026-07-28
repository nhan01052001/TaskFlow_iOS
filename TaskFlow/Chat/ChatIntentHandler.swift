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
        language: String,
        lastTouchedTaskId: UUID? = nil
    ) -> ChatBotReply {
        let matched = IntentMatcher.match(input)
        switch matched.kind {
        case .createTask:
            return handleCreateTask(input: input, taskViewModel: taskViewModel, strings: strings)
        case .editTask:
            return handleEditTask(input: input, taskViewModel: taskViewModel, lastTouchedTaskId: lastTouchedTaskId, strings: strings)
        case .createSpending:
            return handleCreateSpending(input: input, spendingViewModel: spendingViewModel, strings: strings)
        case .queryTasksToday:
            return handleQueryTasksForDay(input: input, taskViewModel: taskViewModel, strings: strings)
        case .querySpending:
            return handleQuerySpending(input: input, spendingViewModel: spendingViewModel, strings: strings)
        case .advice:
            // Local-only fallback when AI is unavailable — advice/analysis
            // needs natural-language reasoning this rule engine can't do,
            // so the best it can offer is the same plain numbers as
            // querySpending rather than an actual recommendation.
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

    private static func handleQueryTasksForDay(input: String, taskViewModel: TaskViewModel, strings: AppStrings) -> ChatBotReply {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        // "Ngày mai có việc gì" was matching this same .queryTasksToday
        // intent (its rules aren't day-specific) but always answering with
        // TODAY's tasks regardless — DateTimeExtractor already knows how to
        // find "mai"/"ngày mốt" in the text, so reuse it here instead of
        // hardcoding "today" as the only possible target day.
        let targetDate = DateTimeExtractor.extract(from: input).date

        guard targetDate != today else {
            let tasks = taskViewModel.todayTasks
            guard !tasks.isEmpty else {
                return ChatBotReply(text: strings.chatTodayTasksEmpty)
            }
            return ChatBotReply(text: "\(strings.chatTodayTasksHeader(tasks.count))\n\(formatTaskLines(tasks, strings: strings))")
        }

        let tasks = taskViewModel.allTasks.filter { cal.isDate($0.dueDate, inSameDayAs: targetDate) }
        let daysAhead = cal.dateComponents([.day], from: today, to: targetDate).day ?? 0
        let dayLabel = daysAhead == 1 ? strings.dayLabelTomorrow : targetDate.formatted(as: "dd/MM/yyyy")

        guard !tasks.isEmpty else {
            return ChatBotReply(text: strings.chatTasksForDayEmpty(dayLabel))
        }
        return ChatBotReply(text: "\(strings.chatTasksForDayHeader(tasks.count, dayLabel))\n\(formatTaskLines(tasks, strings: strings))")
    }

    private static func formatTaskLines(_ tasks: [Task], strings: AppStrings) -> String {
        tasks.map { task -> String in
            let time = task.timeStr.isEmpty ? strings.noTime : task.timeStr
            return "• \(task.title) (\(time))"
        }.joined(separator: "\n")
    }

    private static func handleEditTask(
        input: String, taskViewModel: TaskViewModel, lastTouchedTaskId: UUID?, strings: AppStrings
    ) -> ChatBotReply {
        let target = TaskMatcher.find(in: input, among: taskViewModel.allTasks)
            ?? lastTouchedTaskId.flatMap { id in taskViewModel.allTasks.first { $0.id == id } }

        guard let task = target else {
            return ChatBotReply(text: strings.chatTaskNotFoundForEdit)
        }

        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(input))
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let parsed = DateTimeExtractor.extract(from: input)
        let newPriority = extractPriority(from: folded)

        var changes: [String] = []
        if !parsed.timeStr.isEmpty {
            task.timeStr = parsed.timeStr
            changes.append(strings.chatEditChangeTime(parsed.timeStr))
        }
        // DateTimeExtractor always returns a date (defaulting to today when
        // no "mai"/"ngày mốt" keyword is present) — only treat it as an
        // actual edit when it resolved to something other than today, or a
        // bare follow-up like "thêm độ ưu tiên cao nhé" would silently reset
        // the task's due date back to today.
        if parsed.date != today {
            task.dueDate = parsed.date
            changes.append(strings.chatEditChangeDate(parsed.date.formatted(as: "dd/MM/yyyy")))
        }
        if let newPriority {
            task.priority = newPriority
            changes.append(strings.chatEditChangePriority(newPriority))
        }

        guard !changes.isEmpty else {
            return ChatBotReply(text: strings.chatEditNothingRecognized)
        }

        taskViewModel.applyEdit(task)
        // No actionType here: ChatMessageRow only shows the "Hoàn tác" button
        // when actionType is set, and undoing an edit (restoring the prior
        // time/date/priority) isn't implemented — showing Undo would imply a
        // capability that doesn't exist. relatedEntityId is still returned
        // so ChatViewModel can track this as the last-touched task.
        return ChatBotReply(
            text: strings.chatTaskUpdated(task.title, changes.joined(separator: ", ")),
            relatedEntityId: task.id
        )
    }

    private static func extractPriority(from foldedText: String) -> String? {
        if foldedText.contains("uu tien cao") || foldedText.contains("high priority") { return "Cao" }
        if foldedText.contains("uu tien trung binh") || foldedText.contains("medium priority") { return "Trung bình" }
        if foldedText.contains("uu tien thap") || foldedText.contains("low priority") { return "Thấp" }
        return nil
    }

    private static func handleQuerySpending(input: String, spendingViewModel: SpendingViewModel, strings: AppStrings) -> ChatBotReply {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(input))

        // "Ngày nào chi tiêu nhiều nhất?" asks for the single highest-spending
        // DAY, not the highest-spending category — a different, more granular
        // calculation than the period-total reply below. Still computed
        // deterministically in Swift, never guessed by AI.
        if folded.contains("ngay nao") || folded.contains("which day") {
            return handleQueryTopSpendingDay(folded: folded, spendingViewModel: spendingViewModel, strings: strings)
        }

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

    private static func handleQueryTopSpendingDay(
        folded: String, spendingViewModel: SpendingViewModel, strings: AppStrings
    ) -> ChatBotReply {
        let cal = Calendar.current
        let now = Date()

        let filtered: [SpendingTransaction]
        if folded.contains("tuan") || folded.contains("week") {
            guard let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else {
                return ChatBotReply(text: strings.chatNoSpendingData)
            }
            filtered = spendingViewModel.transactions.filter { $0.date >= weekStart && $0.isExpense }
        } else {
            // Default scope is "this month" — a single day's total is always
            // just today's total, so "today" would make the question moot.
            let comps = cal.dateComponents([.year, .month], from: now)
            filtered = spendingViewModel.transactions.filter {
                let c = cal.dateComponents([.year, .month], from: $0.date)
                return c.year == comps.year && c.month == comps.month && $0.isExpense
            }
        }

        guard !filtered.isEmpty else {
            return ChatBotReply(text: strings.chatNoSpendingData)
        }

        let byDay = Dictionary(grouping: filtered) { cal.startOfDay(for: $0.date) }
            .mapValues { $0.reduce(0) { $0 + abs($1.amount) } }
        guard let topDay = byDay.max(by: { $0.value < $1.value }) else {
            return ChatBotReply(text: strings.chatNoSpendingData)
        }

        return ChatBotReply(text: strings.chatSpendingTopDay(topDay.key.formatted(as: "dd/MM/yyyy"), topDay.value.toCurrency()))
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
