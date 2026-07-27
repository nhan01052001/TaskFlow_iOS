import Foundation
import SwiftData

@Model
final class CustomCategoryRecord {
    @Attribute(.unique) var key: String
    var icon: String
    var colorHex: String
    var lightColorHex: String
    var sortOrder: Int

    init(key: String, icon: String, colorHex: String, lightColorHex: String, sortOrder: Int = 0) {
        self.key = key; self.icon = icon; self.colorHex = colorHex
        self.lightColorHex = lightColorHex; self.sortOrder = sortOrder
    }
}
