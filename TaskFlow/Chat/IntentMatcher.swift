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
                guard haystack.contains(TextNormalizer.foldingDiacritics(phrase)) else { continue }

                // createSpending's keywords ("chi ", "tiêu ", "mua ", "trả ")
                // are short, common words that keep colliding with unrelated
                // phrasing (e.g. "thống kê cho tiêu tháng này" contains
                // "tiêu "). Patching each new collision individually doesn't
                // scale — instead require an actual amount to be present, the
                // one thing every real "log a spending" message has and
                // these false positives never do.
                if rule.kind == .createSpending, AmountExtractor.extract(from: text) == nil {
                    continue
                }
                return MatchedIntent(kind: rule.kind, faqEntry: nil)
            }
        }

        if let entry = ChatFAQData.entries.first(where: { entry in
            entry.keywords.contains { folded.contains(TextNormalizer.foldingDiacritics($0)) }
        }) {
            return MatchedIntent(kind: .faq, faqEntry: entry)
        }

        // Last resort: nothing matched a keyword at all — e.g. "Hôm nay ăn
        // trưa 50.000" has no "chi/tiêu/mua/trả" trigger word, so it never
        // reached createSpending's amount-gated check above. If the message
        // clearly carries a real money amount, treat it as a spending log
        // rather than leaving it unknown. `looksLikeMoney` requires a
        // thousands separator, a k/tr/triệu/m suffix, or a currency marker —
        // a bare number alone (an hour, an age, a year) does not qualify —
        // so this can't misfire on unrelated numeric mentions.
        if AmountExtractor.looksLikeMoney(in: text) {
            return MatchedIntent(kind: .createSpending, faqEntry: nil)
        }

        return MatchedIntent(kind: .unknown, faqEntry: nil)
    }
}
