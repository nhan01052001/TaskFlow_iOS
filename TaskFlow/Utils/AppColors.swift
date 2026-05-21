import SwiftUI

extension Color {
    static let tfPrimary = Color(hex: "#004AC6")
    static let tfPrimaryContainer = Color(hex: "#2563EB")
    static let tfSecondary = Color(hex: "#006C49")
    static let tfTertiary = Color(hex: "#784B00")
    static let tfError = Color(hex: "#BA1A1A")
    static let tfWarning = Color(hex: "#B45309")
    static let tfSuccess = Color(hex: "#15803D")

    static let tfSurface = Color(hex: "#FAF8FF")
    static let tfSurfaceVariant = Color(hex: "#E4E1EC")
    static let tfBackground = Color(hex: "#FAF8FF")

    static let tfSurfaceDark = Color(hex: "#1A1C24")
    static let tfBackgroundDark = Color(hex: "#12141C")
    static let tfSurfaceVariantDark = Color(hex: "#252833")

    static let tfOnPrimary = Color.white
    static let tfOnSurface = Color(hex: "#191B23")
    static let tfOnSurfaceVariant = Color(hex: "#434655")
    static let tfOutline = Color(hex: "#737686")

    static let tfPrimaryLight = Color(hex: "#DAE2FF")
    static let tfSecondaryLight = Color(hex: "#CCEAD8")
    static let tfTertiaryLight = Color(hex: "#FFDDB3")
    static let tfErrorLight = Color(hex: "#FFDAD6")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

struct AppTheme {
    static func priorityColor(_ priority: String) -> Color {
        switch priority {
        case "Cao": return .tfError
        case "Trung bình": return .tfWarning
        default: return .tfSuccess
        }
    }

    static func priorityLightColor(_ priority: String) -> Color {
        switch priority {
        case "Cao": return .tfErrorLight
        case "Trung bình": return .tfTertiaryLight
        default: return .tfSecondaryLight
        }
    }

    static func categoryColor(_ category: String) -> Color {
        switch category {
        case "Công việc": return .tfPrimaryContainer
        case "Cá nhân": return .tfSecondary
        case "Học tập": return .tfTertiary
        default: return .tfOutline
        }
    }

    static func categoryLightColor(_ category: String) -> Color {
        switch category {
        case "Công việc": return .tfPrimaryLight
        case "Cá nhân": return .tfSecondaryLight
        case "Học tập": return .tfTertiaryLight
        default: return Color.gray.opacity(0.2)
        }
    }

    static func categoryIcon(_ category: String) -> String {
        switch category {
        case "Công việc": return "briefcase.fill"
        case "Cá nhân": return "person.fill"
        case "Học tập": return "book.fill"
        default: return "tag.fill"
        }
    }
}
