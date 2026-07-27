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
        } else if containsWord("mai", in: folded) || containsWord("tomorrow", in: folded) {
            date = cal.date(byAdding: .day, value: 1, to: date) ?? date
        }

        return ParsedDateTime(date: date, timeStr: extractTimeStr(from: folded))
    }

    /// Matches `word` as a whole word (word-boundary anchored) rather than a bare
    /// substring, so words like "email"/"mail" don't get misdetected as containing
    /// the date keyword "mai".
    private static func containsWord(_ word: String, in text: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: word)
        guard let regex = try? NSRegularExpression(pattern: "\\b\(escaped)\\b", options: [.caseInsensitive]) else {
            return text.contains(word)
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.firstMatch(in: text, range: range) != nil
    }

    private static func extractTimeStr(from foldedText: String) -> String {
        guard let regex = try? NSRegularExpression(
            pattern: #"(\d{1,2})(?:[:h](\d{2})?)?\s*(gio)?\s*(sang|trua|chieu|toi|am|pm)?"#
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
