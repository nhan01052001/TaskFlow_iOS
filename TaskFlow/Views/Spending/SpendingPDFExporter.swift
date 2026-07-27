import UIKit

// MARK: - SpendingPDFExporter

struct SpendingPDFExporter {

    // A4 in points
    private static let pageW: CGFloat = 595
    private static let pageH: CGFloat = 842
    private static let margin: CGFloat = 48
    private static var contentW: CGFloat { pageW - margin * 2 }

    // Colors
    private static let primary   = UIColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 1)  // #2563EB
    private static let errorC    = UIColor(red: 0.729, green: 0.102, blue: 0.102, alpha: 1)  // #BA1A1A
    private static let successC  = UIColor(red: 0.082, green: 0.502, blue: 0.239, alpha: 1)  // #15803D
    private static let textC     = UIColor(red: 0.098, green: 0.106, blue: 0.137, alpha: 1)  // #191B23
    private static let subC      = UIColor(red: 0.451, green: 0.463, blue: 0.525, alpha: 1)  // #737686
    private static let lightBg   = UIColor(red: 0.953, green: 0.953, blue: 0.996, alpha: 1)  // #F3F3FE
    private static let rowBg     = UIColor(red: 0.972, green: 0.972, blue: 0.984, alpha: 1)

    // MARK: - Public

    static func export(transactions: [SpendingTransaction]) -> URL? {
        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH)
        )
        let dateTag = formattedDate(Date(), format: "dd-MM-yyyy_HH-mm")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("BaoCaoThuChi_\(dateTag).pdf")
        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()
                drawHeader(ctx: ctx, y: &y, transactions: transactions)
                drawSummary(ctx: ctx, y: &y, transactions: transactions)
                drawTransactionList(ctx: ctx, y: &y, transactions: transactions)
            }
        } catch {
            return nil
        }
        return url
    }

    // MARK: - Header

    private static func drawHeader(
        ctx: UIGraphicsPDFRendererContext,
        y: inout CGFloat,
        transactions: [SpendingTransaction]
    ) {
        let cgCtx = ctx.cgContext

        // App tag
        drawText("TaskFlow", at: CGPoint(x: margin, y: y),
                 font: .systemFont(ofSize: 11, weight: .medium), color: primary)
        y += 22

        // Title
        drawText("BÁO CÁO THU CHI", at: CGPoint(x: margin, y: y),
                 font: .systemFont(ofSize: 26, weight: .bold), color: textC)
        y += 38

        // Period (left) + export date (right)
        let cal = Calendar.current
        let month = cal.component(.month, from: Date())
        let year  = cal.component(.year,  from: Date())
        let periodStr = "Tháng \(month)/\(year)"
        let exportStr = "Xuất ngày \(formattedDate(Date(), format: "dd/MM/yyyy HH:mm"))"

        drawText(periodStr, at: CGPoint(x: margin, y: y),
                 font: .systemFont(ofSize: 12), color: subC)
        let expSize = measureText(exportStr, font: .systemFont(ofSize: 12))
        drawText(exportStr,
                 at: CGPoint(x: pageW - margin - expSize.width, y: y),
                 font: .systemFont(ofSize: 12), color: subC)
        y += 20

        // Divider
        drawLine(ctx: cgCtx, from: CGPoint(x: margin, y: y),
                 to: CGPoint(x: pageW - margin, y: y), color: .systemGray4)
        y += 22
    }

    // MARK: - Summary

    private static func drawSummary(
        ctx: UIGraphicsPDFRendererContext,
        y: inout CGFloat,
        transactions: [SpendingTransaction]
    ) {
        let cgCtx = ctx.cgContext

        drawSectionLabel("TỔNG QUAN", at: CGPoint(x: margin, y: y))
        y += 18

        // Stats
        let income  = transactions.filter { !$0.isExpense }.reduce(0) { $0 + $1.amount }
        let expense = transactions.filter {  $0.isExpense  }.reduce(0) { $0 + abs($1.amount) }
        let balance = income - expense

        let boxH: CGFloat = 82
        let boxRect = CGRect(x: margin, y: y, width: contentW, height: boxH)
        cgCtx.setFillColor(lightBg.cgColor)
        UIBezierPath(roundedRect: boxRect, cornerRadius: 10).fill()

        let items: [(String, String, UIColor)] = [
            ("Thu nhập", "+" + income.toCurrency(),   successC),
            ("Chi tiêu", "-" + expense.toCurrency(),   errorC),
            ("Số dư",    (balance >= 0 ? "+" : "-") + abs(balance).toCurrency(),
             balance >= 0 ? successC : errorC)
        ]

        for (i, (label, value, color)) in items.enumerated() {
            let cx = margin + CGFloat(i) * (contentW / 3) + (contentW / 3) / 2

            let labelSize = measureText(label, font: .systemFont(ofSize: 11))
            drawText(label, at: CGPoint(x: cx - labelSize.width / 2, y: y + 14),
                     font: .systemFont(ofSize: 11), color: subC)

            let valueSize = measureText(value, font: .systemFont(ofSize: 15, weight: .bold))
            drawText(value, at: CGPoint(x: cx - valueSize.width / 2, y: y + 34),
                     font: .systemFont(ofSize: 15, weight: .bold), color: color)
        }

        y += boxH + 22
    }

    // MARK: - Transaction List

    private static func drawTransactionList(
        ctx: UIGraphicsPDFRendererContext,
        y: inout CGFloat,
        transactions: [SpendingTransaction]
    ) {
        let cgCtx = ctx.cgContext
        let cal = Calendar.current

        drawSectionLabel("DANH SÁCH GIAO DỊCH", at: CGPoint(x: margin, y: y))
        y += 18

        // Group by day
        let sorted = transactions.sorted { $0.date > $1.date }
        let grouped = Dictionary(grouping: sorted) { cal.startOfDay(for: $0.date) }
        let groups  = grouped.sorted { $0.key > $1.key }

        for group in groups {
            // Ensure space for header + at least 1 row
            if y + 54 > pageH - margin { ctx.beginPage(); y = margin }

            // Day header
            drawText(group.key.sectionHeader(),
                     at: CGPoint(x: margin, y: y),
                     font: .systemFont(ofSize: 12, weight: .semibold), color: textC)
            y += 20

            for tx in group.value {
                if y + 36 > pageH - margin { ctx.beginPage(); y = margin }

                // Row background
                let rowRect = CGRect(x: margin, y: y - 2, width: contentW, height: 32)
                cgCtx.setFillColor(rowBg.cgColor)
                UIBezierPath(roundedRect: rowRect, cornerRadius: 6).fill()

                // Category dot
                cgCtx.setFillColor(uiColor(for: tx.category).cgColor)
                cgCtx.fillEllipse(in: CGRect(x: margin + 10, y: y + 9, width: 8, height: 8))

                // Title (truncated)
                let titleX = margin + 26
                let amtFont = UIFont.systemFont(ofSize: 13, weight: .semibold)
                let amtStr  = (tx.isExpense ? "- " : "+ ") + abs(tx.amount).toCurrency()
                let amtW    = measureText(amtStr, font: amtFont).width
                let maxTitleW = contentW - 26 - amtW - 12

                let titleAttr: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 13, weight: .medium),
                    .foregroundColor: textC
                ]
                let truncTitle = truncated(tx.title, maxWidth: maxTitleW, attrs: titleAttr)
                drawText(truncTitle, at: CGPoint(x: titleX, y: y + 2),
                         font: .systemFont(ofSize: 13, weight: .medium), color: textC)

                // Sub: category + time
                let sub = "\(tx.category.rawValue)  \(tx.date.timeString())"
                drawText(sub, at: CGPoint(x: titleX, y: y + 18),
                         font: .systemFont(ofSize: 10), color: subC)

                // Amount
                let amtColor = tx.isExpense ? errorC : successC
                let amtSize  = measureText(amtStr, font: amtFont)
                drawText(amtStr,
                         at: CGPoint(x: pageW - margin - amtSize.width, y: y + 8),
                         font: amtFont, color: amtColor)

                y += 36
            }
            y += 8
        }

        // Footer
        if y + 30 > pageH - margin { ctx.beginPage(); y = margin }
        y += 12
        drawLine(ctx: cgCtx,
                 from: CGPoint(x: margin, y: y),
                 to:   CGPoint(x: pageW - margin, y: y),
                 color: .systemGray4)
        y += 10

        let footer = "Tạo bởi TaskFlow  •  \(formattedDate(Date(), format: "dd/MM/yyyy HH:mm"))"
        let footerFont = UIFont.systemFont(ofSize: 9)
        let footerW = measureText(footer, font: footerFont).width
        drawText(footer, at: CGPoint(x: pageW / 2 - footerW / 2, y: y),
                 font: footerFont, color: .systemGray3)
    }

    // MARK: - Drawing Helpers

    private static func drawText(
        _ str: String, at pt: CGPoint,
        font: UIFont, color: UIColor
    ) {
        let attr: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color
        ]
        str.draw(at: pt, withAttributes: attr)
    }

    private static func drawSectionLabel(_ str: String, at pt: CGPoint) {
        let attr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: subC,
            .kern: 0.8
        ]
        str.draw(at: pt, withAttributes: attr)
    }

    private static func drawLine(
        ctx: CGContext,
        from: CGPoint, to: CGPoint, color: UIColor
    ) {
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(0.5)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()
    }

    private static func measureText(_ str: String, font: UIFont) -> CGSize {
        (str as NSString).size(withAttributes: [.font: font])
    }

    private static func truncated(
        _ str: String, maxWidth: CGFloat,
        attrs: [NSAttributedString.Key: Any]
    ) -> String {
        var result = str
        while (result as NSString).size(withAttributes: attrs).width > maxWidth && !result.isEmpty {
            result = String(result.dropLast())
        }
        if result.count < str.count { result += "…" }
        return result
    }

    private static func formattedDate(_ date: Date, format: String) -> String {
        let f = DateFormatter()
        f.dateFormat = format
        return f.string(from: date)
    }

    private static func uiColor(for category: SpendingCategory) -> UIColor {
        switch category {
        case .food:        return UIColor(red: 0.961, green: 0.620, blue: 0.043, alpha: 1)
        case .transport:   return UIColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1)
        case .bills:       return UIColor(red: 0.506, green: 0.549, blue: 0.973, alpha: 1)
        case .shopping:    return UIColor(red: 0.957, green: 0.451, blue: 0.714, alpha: 1)
        case .income:      return UIColor(red: 0.133, green: 0.773, blue: 0.369, alpha: 1)
        case .all, .other: return UIColor.systemGray
        }
    }
}
