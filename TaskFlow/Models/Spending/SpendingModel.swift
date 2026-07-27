import SwiftUI
import Foundation
import SwiftData

// MARK: - Spending Category

enum SpendingCategory: String, CaseIterable, Identifiable, Codable {
    case all = "Tất cả"
    case food = "Ăn uống"
    case transport = "Di chuyển"
    case bills = "Hóa đơn"
    case shopping = "Mua sắm"
    case income = "Thu nhập"
    case other = "Khác"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all:       return "square.grid.2x2.fill"
        case .food:      return "fork.knife"
        case .transport: return "car.fill"
        case .bills:     return "bolt.fill"
        case .shopping:  return "bag.fill"
        case .income:    return "banknote.fill"
        case .other:     return "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .all:       return .tfPrimaryContainer
        case .food:      return Color(hex: "#F59E0B")
        case .transport: return Color(hex: "#10B981")
        case .bills:     return Color(hex: "#818CF8")
        case .shopping:  return Color(hex: "#F472B6")
        case .income:    return Color(hex: "#22C55E")
        case .other:     return Color(hex: "#737686")
        }
    }

    var lightColor: Color {
        switch self {
        case .all:       return Color.tfPrimaryContainer.opacity(0.15)
        case .food:      return Color(hex: "#FEF3C7")
        case .transport: return Color(hex: "#D1FAE5")
        case .bills:     return Color(hex: "#EDE9FE")
        case .shopping:  return Color(hex: "#FCE7F3")
        case .income:    return Color(hex: "#DCFCE7")
        case .other:     return Color.gray.opacity(0.15)
        }
    }
}

// MARK: - Transaction

@Model
final class SpendingTransaction {
    @Attribute(.unique) var id: UUID
    var title: String
    var amount: Double
    var categoryRaw: String
    var date: Date
    var note: String

    var category: SpendingCategory {
        get { SpendingCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }
    var isExpense: Bool { amount < 0 }

    init(id: UUID = UUID(), title: String, amount: Double,
         category: SpendingCategory, date: Date = Date(), note: String = "") {
        self.id = id; self.title = title; self.amount = amount
        self.categoryRaw = category.rawValue; self.date = date; self.note = note
    }

    init(id: UUID = UUID(), title: String, amount: Double,
         categoryRaw: String, date: Date = Date(), note: String = "") {
        self.id = id; self.title = title; self.amount = amount
        self.categoryRaw = categoryRaw; self.date = date; self.note = note
    }
}

// MARK: - Chart Period

enum ChartPeriod: String, CaseIterable {
    case day = "Ngày"
    case week = "Tuần"
    case month = "Tháng"
}

// MARK: - Chart Data Point

struct ChartDataPoint: Identifiable {
    let id = UUID()
    let label: String
    let amount: Double
    let date: Date
}
