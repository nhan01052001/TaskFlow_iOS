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
