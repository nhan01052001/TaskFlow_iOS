import Foundation
import SwiftUI

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var dayInt: Int { Calendar.current.component(.day, from: self) }
    var monthInt: Int { Calendar.current.component(.month, from: self) }
    var yearInt: Int { Calendar.current.component(.year, from: self) }
    var weekdayInt: Int { Calendar.current.component(.weekday, from: self) }

    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }

    func formatted(as format: String) -> String {
        let f = DateFormatter()
        f.dateFormat = format
        return f.string(from: self)
    }

    static func from(year: Int, month: Int, day: Int) -> Date? {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day
        return Calendar.current.date(from: c)
    }

    func daysInMonth() -> Int {
        let range = Calendar.current.range(of: .day, in: .month, for: self)!
        return range.count
    }

    func firstWeekdayOfMonth() -> Int {
        let components = Calendar.current.dateComponents([.year, .month], from: self)
        let firstDay = Calendar.current.date(from: components)!
        var weekday = Calendar.current.component(.weekday, from: firstDay)
        weekday = (weekday + 5) % 7
        return weekday
    }
}

extension View {
    func cardStyle(isDark: Bool = false) -> some View {
        self
            .background(isDark ? Color.tfSurfaceDark : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.black.opacity(isDark ? 0.3 : 0.06), radius: 8, x: 0, y: 2)
    }

    func primaryButton() -> some View {
        self
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.tfPrimaryContainer)
            .foregroundStyle(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
    }

    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

extension String {
    var isNotEmpty: Bool { !isEmpty }
}

extension UserDefaults {
    nonisolated(unsafe) static let taskflowSuite = UserDefaults(suiteName: "taskflow_prefs") ?? .standard

    var userName: String {
        get { string(forKey: "user_name") ?? "" }
        set { set(newValue, forKey: "user_name") }
    }
    var userEmail: String {
        get { string(forKey: "user_email") ?? "" }
        set { set(newValue, forKey: "user_email") }
    }
    var userAvatarUrl: String {
        get { string(forKey: "user_avatar_url") ?? "" }
        set { set(newValue, forKey: "user_avatar_url") }
    }
    var userQuote: String {
        get { string(forKey: "user_quote") ?? "\"Hành trình ngàn dặm bắt đầu từ một bước chân.\"" }
        set { set(newValue, forKey: "user_quote") }
    }
    var dailyGoal: Int {
        get { integer(forKey: "daily_goal") == 0 ? 5 : integer(forKey: "daily_goal") }
        set { set(newValue, forKey: "daily_goal") }
    }
    var isSetupComplete: Bool {
        get { bool(forKey: "is_setup_complete") }
        set { set(newValue, forKey: "is_setup_complete") }
    }
    var isDarkMode: Bool {
        get { bool(forKey: "is_dark_mode") }
        set { set(newValue, forKey: "is_dark_mode") }
    }
    var language: String {
        get { string(forKey: "language") ?? "vi" }
        set { set(newValue, forKey: "language") }
    }
    var notificationOffset: Int {
        get { integer(forKey: "notification_offset") == 0 ? 10 : integer(forKey: "notification_offset") }
        set { set(newValue, forKey: "notification_offset") }
    }
}
