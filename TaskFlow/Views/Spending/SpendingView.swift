import SwiftUI

// MARK: - SpendingView (Tab Chi tiêu)

struct SpendingView: View {
    @ObservedObject var viewModel: SpendingViewModel
    @Environment(\.colorScheme) var colorScheme
    @State private var showAllSpending = false
    @State private var selectedTransaction: SpendingTransaction?
    @State private var exportURL: URL?
    @State private var showExportSheet = false
    @State private var isExporting = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // ── Header ──
                    SpendingHeaderView(isExporting: isExporting) {
                        exportPDF()
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // ── Tổng chi tiêu ──
                    TotalSpendingCard(viewModel: viewModel)
                        .padding(.horizontal)

                    // ── Today / Week summary ──
                    HStack(spacing: 12) {
                        SpendingSummaryCard(
                            label: "Hôm nay",
                            amount: viewModel.totalToday,
                            icon: "sun.max.fill",
                            color: Color(hex: "#F59E0B")
                        )
                        SpendingSummaryCard(
                            label: "Tuần này",
                            amount: viewModel.totalThisWeek,
                            icon: "calendar.badge.clock",
                            color: Color.tfPrimaryContainer
                        )
                    }
                    .padding(.horizontal)

                    // ── Biểu đồ chi tiêu ──
                    SpendingChartCard(viewModel: viewModel)
                        .padding(.horizontal)

                    // ── Giao dịch gần đây ──
                    RecentTransactionsSection(
                        viewModel: viewModel,
                        onSeeAll: { showAllSpending = true },
                        onTapTransaction: { selectedTransaction = $0 }
                    )
                    .padding(.horizontal)

                    Color.clear.frame(height: 80)
                }
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showAllSpending) {
                AllSpendingView(viewModel: viewModel)
            }
            .navigationDestination(item: $selectedTransaction) { tx in
                SpendingDetailView(transaction: tx, viewModel: viewModel)
            }
            .sheet(isPresented: $showExportSheet) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }

    private func exportPDF() {
        guard !isExporting else { return }
        isExporting = true
        let txs = viewModel.transactions
        DispatchQueue.global(qos: .userInitiated).async {
            let url = SpendingPDFExporter.export(transactions: txs)
            DispatchQueue.main.async {
                isExporting = false
                if let url {
                    exportURL = url
                    showExportSheet = true
                }
            }
        }
    }
}

// MARK: - Header

struct SpendingHeaderView: View {
    var isExporting: Bool = false
    var onExport: () -> Void = {}
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Chi tiêu")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                Text("Quản lý tài chính cá nhân")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.tfOutline)
            }
            Spacer()
            Button(action: onExport) {
                ZStack {
                    Circle()
                        .fill(Color.tfPrimaryContainer.opacity(0.12))
                        .frame(width: 40, height: 40)
                    if isExporting {
                        ProgressView()
                            .tint(Color.tfPrimaryContainer)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(isExporting)
        }
    }
}

// MARK: - Total Spending Card

struct TotalSpendingCard: View {
    @ObservedObject var viewModel: SpendingViewModel
    @Environment(\.colorScheme) var colorScheme

    var changeIsDown: Bool { viewModel.monthlyChangePercent <= 0 }
    var changeAbs: Double { abs(viewModel.monthlyChangePercent) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TỔNG CHI TIÊU THÁNG NÀY")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.tfOutline)
                .tracking(0.5)

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(viewModel.totalThisMonth.toCurrency())
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)

                if changeAbs > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: changeIsDown ? "arrow.down.right" : "arrow.up.right")
                            .font(.system(size: 11, weight: .semibold))
                        Text(String(format: "%.0f%%", changeAbs))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(changeIsDown ? Color.tfSuccess : Color.tfError)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((changeIsDown ? Color.tfSuccess : Color.tfError).opacity(0.12))
                    .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Summary Card

struct SpendingSummaryCard: View {
    let label: String
    let amount: Double
    let icon: String
    let color: Color
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.tfOutline)
                Text(amount.toCurrency())
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer()
        }
        .padding(12)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 4, x: 0, y: 1)
    }
}

// MARK: - Spending Chart Card

struct SpendingChartCard: View {
    @ObservedObject var viewModel: SpendingViewModel
    @Environment(\.colorScheme) var colorScheme
    @State private var selectedIndex: Int? = nil

    private var data: [ChartDataPoint] { viewModel.chartData }
    private var maxAmount: Double { data.map(\.amount).max() ?? 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title + Period Picker — đặt riêng 2 dòng tránh bể layout
            HStack {
                Text("Biểu đồ chi tiêu")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                Spacer()
                periodPicker
            }

            // Selected info
            if let idx = selectedIndex, idx < data.count {
                let pt = data[idx]
                HStack(spacing: 4) {
                    Text(pt.label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.tfOutline)
                    Text("·")
                        .foregroundStyle(Color.tfOutline)
                    Text(pt.amount.toCurrency())
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.tfPrimaryContainer)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Bar Chart
            GeometryReader { geo in
                HStack(alignment: .bottom, spacing: barSpacing(geo)) {
                    ForEach(Array(data.enumerated()), id: \.offset) { idx, pt in
                        BarView(
                            point: pt,
                            maxAmount: max(maxAmount, 1),
                            isSelected: selectedIndex == idx,
                            chartHeight: geo.size.height - 28,
                            onTap: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                    selectedIndex = selectedIndex == idx ? nil : idx
                                }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .bottom)
                .padding(.bottom, 24)
            }
            .frame(height: 180)
        }
        .padding(16)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 6, x: 0, y: 2)
        .onChange(of: viewModel.selectedPeriod) { _ in selectedIndex = nil }
    }

    private var periodPicker: some View {
        HStack(spacing: 2) {
            ForEach(ChartPeriod.allCases, id: \.self) { period in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        viewModel.selectedPeriod = period
                    }
                } label: {
                    Text(period.rawValue)
                        .font(.system(size: 12, weight: viewModel.selectedPeriod == period ? .semibold : .regular))
                        .foregroundStyle(viewModel.selectedPeriod == period ? .white : Color.tfOutline)
                        .fixedSize()                           // ← không wrap text
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            viewModel.selectedPeriod == period
                            ? Color.tfPrimaryContainer
                            : Color.clear
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color.tfSurfaceVariant.opacity(0.6))
        .clipShape(Capsule())
        .fixedSize()                                           // ← không cho picker co lại
    }

    private func barSpacing(_ geo: GeometryProxy) -> CGFloat {
        let total = geo.size.width
        let bars = CGFloat(data.count)
        let barW: CGFloat = 28
        return max(4, (total - bars * barW) / max(bars - 1, 1))
    }
}

// MARK: - Bar View

struct BarView: View {
    let point: ChartDataPoint
    let maxAmount: Double
    let isSelected: Bool
    let chartHeight: CGFloat
    let onTap: () -> Void

    private var ratio: CGFloat {
        guard maxAmount > 0 else { return 0 }
        return CGFloat(point.amount / maxAmount)
    }
    private var barHeight: CGFloat { max(4, ratio * chartHeight) }

    var body: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            // Bar
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.tfPrimaryContainer : Color.tfPrimaryContainer.opacity(0.45))
                .frame(width: 28, height: barHeight)
                .overlay(
                    isSelected
                    ? RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color.tfPrimaryContainer, lineWidth: 1.5)
                    : nil
                )
                .scaleEffect(isSelected ? 1.05 : 1.0, anchor: .bottom)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)

            // Label
            Text(point.label)
                .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.tfPrimaryContainer : Color.tfOutline)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { onTap() }
    }
}

// MARK: - Recent Transactions Section

struct RecentTransactionsSection: View {
    @ObservedObject var viewModel: SpendingViewModel
    let onSeeAll: () -> Void
    var onTapTransaction: ((SpendingTransaction) -> Void)? = nil
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Giao dịch gần đây")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                Spacer()
            }

            if viewModel.recentTransactions.isEmpty {
                // Empty state
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundStyle(Color.tfOutline.opacity(0.4))
                    Text("Chưa có giao dịch nào")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.tfOutline)
                    Text("Nhấn + để thêm giao dịch đầu tiên")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.tfOutline.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                VStack(spacing: 10) {
                    ForEach(viewModel.recentTransactions) { tx in
                        TransactionRow(transaction: tx)
                            .onTapGesture { onTapTransaction?(tx) }
                    }
                }

                Button(action: onSeeAll) {
                    Text("Xem tất cả")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.tfPrimaryContainer)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
            }
        }
    }
}

// MARK: - Transaction Row (shared)

struct TransactionRow: View {
    let transaction: SpendingTransaction
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(transaction.category.lightColor)
                    .frame(width: 44, height: 44)
                Image(systemName: transaction.category.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(transaction.category.color)
            }

            // Title + time
            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    .lineLimit(1)
                Text(transaction.date.relativeTime())
                    .font(.system(size: 12))
                    .foregroundStyle(Color.tfOutline)
            }

            Spacer()

            // Amount
            Text((transaction.isExpense ? "- " : "+ ") + abs(transaction.amount).toCurrency())
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(transaction.isExpense ? Color.tfError : Color.tfSuccess)
        }
        .padding(12)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.15 : 0.04), radius: 3, x: 0, y: 1)
    }
}

