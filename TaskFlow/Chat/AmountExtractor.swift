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

    /// Stricter than `extract`: true only when a number in `text` is
    /// unambiguously formatted as money — a thousands-separated group
    /// ("50.000"), a k/tr/triệu/m suffix ("50k", "2tr"), or an explicit
    /// currency marker ("50000đ", "500 vnd"). Used where there's no
    /// spending-verb keyword to gate on, so a bare number that just
    /// happens to appear in the message (an hour, an age, a year) must
    /// not be mistaken for an amount.
    static func looksLikeMoney(in text: String) -> Bool {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(text))
        guard let regex = try? NSRegularExpression(
            pattern: #"[0-9]+([.,][0-9]{3})+(k|tr|trieu|m)?|[0-9]+\s*(k|tr|trieu|m)\b|[0-9]+\s*(d|vnd|dong)\b"#
        ) else { return false }
        let range = NSRange(location: 0, length: (folded as NSString).length)
        return regex.firstMatch(in: folded, range: range) != nil
    }
}
