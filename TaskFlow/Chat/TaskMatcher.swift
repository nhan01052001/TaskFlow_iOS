import Foundation

/// Finds which existing task a chat message (e.g. an edit command) is
/// talking about, by looking for a task's title inside the message text.
enum TaskMatcher {
    /// Picks the task whose title appears in `text`. When more than one
    /// title matches (e.g. both "họp" and "họp nhóm" are task titles), the
    /// longest — i.e. most specific — match wins.
    static func find(in text: String, among tasks: [Task]) -> Task? {
        let folded = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(text))
        let candidates = tasks.filter { task in
            let foldedTitle = TextNormalizer.foldingDiacritics(TextNormalizer.normalize(task.title))
            return !foldedTitle.isEmpty && folded.contains(foldedTitle)
        }
        return candidates.max { $0.title.count < $1.title.count }
    }
}
