import Foundation

enum ChatCategoryData {
    static let taskCategoryAliases: [CategoryAlias] = [
        CategoryAlias(canonicalKey: "Công việc", keywords: ["công việc", "work", "job"]),
        CategoryAlias(canonicalKey: "Cá nhân", keywords: ["cá nhân", "personal"]),
        CategoryAlias(canonicalKey: "Học tập", keywords: ["học tập", "học bài", "study", "school"]),
        CategoryAlias(canonicalKey: "Sức khoẻ", keywords: ["sức khoẻ", "sức khỏe", "health", "gym", "tập thể dục"]),
        CategoryAlias(canonicalKey: "Mua sắm", keywords: ["mua sắm", "shopping"]),
        CategoryAlias(canonicalKey: "Tài chính", keywords: ["tài chính", "finance"]),
        CategoryAlias(canonicalKey: "Khác", keywords: ["other"]),
    ]

    static let spendingCategoryAliases: [CategoryAlias] = [
        CategoryAlias(canonicalKey: SpendingCategory.food.rawValue, keywords: ["ăn uống", "ăn sáng", "ăn trưa", "ăn tối", "food", "breakfast", "lunch", "dinner"]),
        CategoryAlias(canonicalKey: SpendingCategory.transport.rawValue, keywords: ["di chuyển", "xăng", "taxi", "grab", "transport", "gas", "fuel"]),
        CategoryAlias(canonicalKey: SpendingCategory.bills.rawValue, keywords: ["hóa đơn", "hoá đơn", "điện nước", "bill", "bills"]),
        CategoryAlias(canonicalKey: SpendingCategory.shopping.rawValue, keywords: ["mua sắm", "shopping"]),
        CategoryAlias(canonicalKey: SpendingCategory.income.rawValue, keywords: ["thu nhập", "lương", "income", "salary"]),
        CategoryAlias(canonicalKey: SpendingCategory.other.rawValue, keywords: ["khác", "other"]),
    ]
}
