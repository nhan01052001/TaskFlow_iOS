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
        result = result.replacingOccurrences(
            of: #"\d{1,2}(?:[:h]\d{0,2}|\s*(?:am|pm))"#,
            with: " ",
            options: [.regularExpression, .caseInsensitive]
        )
        result = result.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",.")))
    }
}
