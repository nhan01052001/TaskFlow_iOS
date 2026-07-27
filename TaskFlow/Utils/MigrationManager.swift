import Foundation
import SwiftData

struct MigrationManager {

    static func migrateIfNeeded(context: ModelContext) {
        migrateSpending(context: context)
        migrateCategories(context: context)
    }

    private static func migrateSpending(context: ModelContext) {
        let doneKey = "spending_migrated_sd_v1"
        guard !UserDefaults.standard.bool(forKey: doneKey) else { return }
        defer { UserDefaults.standard.set(true, forKey: doneKey) }

        guard let dicts = UserDefaults.standard.array(forKey: "spending_transactions") as? [[String: Any]],
              !dicts.isEmpty else { return }

        for d in dicts {
            guard let idStr  = d["id"]       as? String, let id = UUID(uuidString: idStr),
                  let title  = d["title"]    as? String,
                  let amount = d["amount"]   as? Double,
                  let catRaw = d["category"] as? String,
                  let ts     = d["date"]     as? Double else { continue }
            let note = d["note"] as? String ?? ""
            context.insert(SpendingTransaction(
                id: id, title: title, amount: amount,
                categoryRaw: catRaw, date: Date(timeIntervalSince1970: ts), note: note
            ))
        }
        try? context.save()
        UserDefaults.standard.removeObject(forKey: "spending_transactions")
    }

    private static func migrateCategories(context: ModelContext) {
        let doneKey = "category_migrated_sd_v1"
        guard !UserDefaults.standard.bool(forKey: doneKey) else { return }
        defer { UserDefaults.standard.set(true, forKey: doneKey) }

        struct OldEntry: Codable { let key, icon, colorHex, lightColorHex: String }
        guard let data = UserDefaults.standard.data(forKey: "category_custom_v1"),
              let items = try? JSONDecoder().decode([OldEntry].self, from: data),
              !items.isEmpty else { return }

        for (i, item) in items.enumerated() {
            context.insert(CustomCategoryRecord(
                key: item.key, icon: item.icon,
                colorHex: item.colorHex, lightColorHex: item.lightColorHex,
                sortOrder: i
            ))
        }
        try? context.save()
        UserDefaults.standard.removeObject(forKey: "category_custom_v1")
    }
}
