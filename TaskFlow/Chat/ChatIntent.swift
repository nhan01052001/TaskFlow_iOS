import Foundation

enum IntentKind {
    case createTask, editTask, createSpending, queryTasksToday, querySpending, advice, faq, unknown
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
        // Checked first: "phân tích chi tiêu tháng này" should be treated as
        // a request for AI-explained insight, not a plain number lookup —
        // and without this ahead of createSpending, "phân tích chi tiêu"
        // would falsely match createSpending's bare "chi " keyword.
        IntentRule(
            kind: .advice,
            vi: [
                "phân tích", "tư vấn", "gợi ý tiết kiệm", "cách tiết kiệm",
                "tiết kiệm hơn", "lời khuyên",
            ],
            en: [
                "analyze", "analysis", "advice", "saving tips",
                "how can i save", "insight",
            ]
        ),
        // Checked before createTask/queryTasksToday: "chỉnh sửa việc X thành
        // Y" or a bare follow-up like "thêm độ ưu tiên cao nhé" (referring
        // back to the task just touched) must never fall through to the
        // free-form AI fallback, which has no ability to actually edit
        // anything and would otherwise hallucinate a fake confirmation.
        IntentRule(
            kind: .editTask,
            vi: [
                "chỉnh sửa việc", "chỉnh sửa công việc", "sửa việc", "sửa công việc",
                "cập nhật việc", "cập nhật công việc", "đổi giờ việc", "sửa giờ việc",
                "đổi ưu tiên", "sửa ưu tiên", "thêm ưu tiên",
                "đổi độ ưu tiên", "sửa độ ưu tiên", "thêm độ ưu tiên",
            ],
            en: ["edit task", "update task", "change task", "change priority", "set priority"]
        ),
        IntentRule(
            kind: .queryTasksToday,
            vi: [
                "có việc gì", "làm gì hôm nay", "việc hôm nay",
                "kiểm tra công việc", "xem công việc", "danh sách công việc",
                "công việc chưa hoàn thành", "việc chưa hoàn thành", "chưa hoàn thành",
            ],
            en: [
                "what's on today", "tasks today", "today's tasks", "what do i have today",
                "check tasks", "check my tasks", "pending tasks", "unfinished tasks", "incomplete tasks",
            ]
        ),
        IntentRule(
            kind: .querySpending,
            vi: [
                "bao nhiêu", "nhiều nhất", "tiêu gì",
                "kiểm tra chi tiêu", "xem chi tiêu", "tổng chi tiêu",
                "báo cáo chi tiêu", "chi tiêu trong tháng", "chi tiêu tháng này",
                "chi tiêu tuần này", "chi tiêu hôm nay", "thống kê chi tiêu",
                "thống kê chi", "thống kê tiêu",
            ],
            en: [
                "how much", "spending this", "most on",
                "check spending", "view spending", "total spending", "spending report",
                "spending stats", "spending statistics",
            ]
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
