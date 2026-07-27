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
            result = removeWholeWord(phrase, from: result)
        }
        result = result.replacingOccurrences(
            of: #"\d{1,2}(?:[:h]\d{0,2}|\s*(?:am|pm)\b)"#,
            with: " ",
            options: [.regularExpression, .caseInsensitive]
        )
        result = result.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",.")))
    }

    /// Removes `phrase` only when it appears as a whole word/phrase (word-boundary
    /// anchored), so bare substring matches like "mai" inside "email" are not
    /// stripped out of unrelated words.
    private static func removeWholeWord(_ phrase: String, from text: String) -> String {
        let escaped = NSRegularExpression.escapedPattern(for: phrase)
        guard let regex = try? NSRegularExpression(pattern: "\\b\(escaped)\\b", options: [.caseInsensitive]) else {
            return text
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
    }
}
