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
