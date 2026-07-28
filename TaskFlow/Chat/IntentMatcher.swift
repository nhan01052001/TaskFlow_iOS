import Foundation

enum IntentMatcher {
    static func match(_ text: String) -> MatchedIntent {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(text))

        // "trả " (createSpending trigger) folds to "tra ", which collides with
        // the unrelated verb "tra" in "kiểm tra" ("check") — e.g. "kiểm tra
        // công việc..." was misdetected as createSpending. Strip that specific
        // phrase before matching createSpending so the collision can't fire,
        // without touching how any other rule reads the text.
        let foldedForCreateSpending = folded.replacingOccurrences(of: "kiem tra", with: "kiem xem")

        for rule in ChatIntentRules.orderedRules {
            let haystack = rule.kind == .createSpending ? foldedForCreateSpending : folded
            for phrase in rule.vi + rule.en {
                if haystack.contains(TextNormalizer.foldingDiacritics(phrase)) {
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
