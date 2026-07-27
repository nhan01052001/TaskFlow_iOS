import SwiftUI
import Foundation

// MARK: - CategoryInfo

struct CategoryInfo: Identifiable {
    let key: String          // canonical stored value (task.category)
    var icon: String
    var colorHex: String
    var lightColorHex: String
    let isBuiltIn: Bool

    var id: String { key }
    var color: Color { Color(hex: colorHex) }
    var lightColor: Color { Color(hex: lightColorHex) }
}

// MARK: - CategoryManager

@MainActor
class CategoryManager: ObservableObject {
    static let shared = CategoryManager()

    private static let colorPalette: [(String, String)] = [
        ("#8B5CF6", "#F5F3FF"), ("#EC4899", "#FDF2F8"), ("#F97316", "#FFF7ED"),
        ("#14B8A6", "#F0FDFA"), ("#84CC16", "#F7FEE7"), ("#A16207", "#FEFCE8"),
        ("#3B82F6", "#EFF6FF"), ("#64748B", "#F8FAFC"),
    ]

    private static let iconPalette: [String] = [
        "star.fill", "bolt.fill", "flame.fill", "leaf.fill",
        "music.note", "gamecontroller.fill", "pawprint.fill", "tag.fill",
    ]

    let builtIn: [CategoryInfo] = [
        CategoryInfo(key: "Công việc",  icon: "briefcase.fill",      colorHex: "#2563EB", lightColorHex: "#EFF6FF", isBuiltIn: true),
        CategoryInfo(key: "Cá nhân",   icon: "person.fill",          colorHex: "#059669", lightColorHex: "#ECFDF5", isBuiltIn: true),
        CategoryInfo(key: "Học tập",   icon: "graduationcap.fill",   colorHex: "#D97706", lightColorHex: "#FFFBEB", isBuiltIn: true),
        CategoryInfo(key: "Sức khoẻ",  icon: "heart.fill",           colorHex: "#DC2626", lightColorHex: "#FEF2F2", isBuiltIn: true),
        CategoryInfo(key: "Mua sắm",   icon: "cart.fill",            colorHex: "#7C3AED", lightColorHex: "#F5F3FF", isBuiltIn: true),
        CategoryInfo(key: "Tài chính", icon: "banknote.fill",        colorHex: "#0D9488", lightColorHex: "#F0FDFA", isBuiltIn: true),
        CategoryInfo(key: "Khác",      icon: "square.grid.2x2.fill", colorHex: "#6B7280", lightColorHex: "#F9FAFB", isBuiltIn: true),
    ]

    @Published var custom: [CategoryInfo] = []
    var all: [CategoryInfo] { builtIn + custom }

    private var repository: CategoryRepository?
    private var isConfigured = false

    init() { loadFromUserDefaults() }

    func configure(repository: CategoryRepository) {
        guard !isConfigured else { return }
        isConfigured = true
        self.repository = repository
        loadFromSwiftData()
    }

    func addCategory(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !all.contains(where: { $0.key.lowercased() == trimmed.lowercased() }) else { return }
        let idx = custom.count % Self.colorPalette.count
        let (colorHex, lightHex) = Self.colorPalette[idx]
        let icon = Self.iconPalette[custom.count % Self.iconPalette.count]
        let info = CategoryInfo(key: trimmed, icon: icon, colorHex: colorHex, lightColorHex: lightHex, isBuiltIn: false)
        custom.append(info)
        if let repo = repository {
            repo.insert(CustomCategoryRecord(key: trimmed, icon: icon, colorHex: colorHex,
                                              lightColorHex: lightHex, sortOrder: custom.count - 1))
            repo.save()
        }
    }

    func deleteCategory(key: String) {
        custom.removeAll { $0.key == key }
        repository?.delete(key: key)
        repository?.save()
    }

    // MARK: - Lookup helpers

    func info(for key: String) -> CategoryInfo? { all.first { $0.key == key } }
    func color(for key: String) -> Color { info(for: key)?.color ?? AppTheme.categoryColor(key) }
    func lightColor(for key: String) -> Color { info(for: key)?.lightColor ?? AppTheme.categoryLightColor(key) }
    func icon(for key: String) -> String { info(for: key)?.icon ?? AppTheme.categoryIcon(key) }

    // MARK: - Private persistence

    private func loadFromSwiftData() {
        guard let repo = repository else { return }
        custom = repo.fetchCustom().map {
            CategoryInfo(key: $0.key, icon: $0.icon, colorHex: $0.colorHex,
                        lightColorHex: $0.lightColorHex, isBuiltIn: false)
        }
    }

    private func loadFromUserDefaults() {
        struct CategoryData: Codable { let key, icon, colorHex, lightColorHex: String }
        guard let data = UserDefaults.standard.data(forKey: "category_custom_v1"),
              let items = try? JSONDecoder().decode([CategoryData].self, from: data) else { return }
        custom = items.map {
            CategoryInfo(key: $0.key, icon: $0.icon, colorHex: $0.colorHex,
                        lightColorHex: $0.lightColorHex, isBuiltIn: false)
        }
    }
}
