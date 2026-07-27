import SwiftUI

// MARK: - AllSpendingView

struct AllSpendingView: View {
    @ObservedObject var viewModel: SpendingViewModel
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var selectedTransaction: SpendingTransaction?

    private var filteredGroups: [(key: Date, value: [SpendingTransaction])] {
        if searchText.isEmpty { return viewModel.groupedTransactions }
        let q = searchText.lowercased()
        return viewModel.groupedTransactions.compactMap { group in
            let filtered = group.value.filter { $0.title.lowercased().contains(q) }
            return filtered.isEmpty ? nil : (key: group.key, value: filtered)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // ── Custom Nav Bar (fixed) ──
            AllSpendingNavBar(dismiss: { dismiss() })
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)

            Divider().opacity(0.3)

            // ── Toàn bộ content trong 1 ScrollView duy nhất ──
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Color.tfOutline)
                        TextField("Tìm kiếm giao dịch...", text: $searchText)
                            .font(.system(size: 14))
                    }
                    .padding(12)
                    .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                    .padding(.top, 12)
                    .padding(.bottom, 10)

                    // Category Filter
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SpendingCategory.allCases, id: \.self) { cat in
                                CategoryFilterChip(
                                    category: cat,
                                    isSelected: viewModel.selectedCategory == cat
                                ) {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        viewModel.selectedCategory = cat
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 10)

                    Divider().opacity(0.3)

                    // Transaction list
                    if filteredGroups.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "tray")
                                .font(.system(size: 44))
                                .foregroundStyle(Color.tfOutline.opacity(0.4))
                            Text("Không tìm thấy giao dịch")
                                .foregroundStyle(Color.tfOutline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    } else {
                        LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                            ForEach(filteredGroups, id: \.key) { group in
                                Section {
                                    VStack(spacing: 10) {
                                        ForEach(group.value) { tx in
                                            AllSpendingRow(transaction: tx,
                                                           onTap: { selectedTransaction = tx }) {
                                                viewModel.deleteTransaction(tx)
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                    .padding(.bottom, 16)
                                } header: {
                                    AllSpendingSectionHeader(
                                        date: group.key,
                                        transactions: group.value
                                    )
                                }
                            }
                        }
                    }

                    Color.clear.frame(height: 100)
                }
            }
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
        .navigationBarHidden(true)
        .navigationDestination(item: $selectedTransaction) { tx in
            SpendingDetailView(transaction: tx, viewModel: viewModel)
        }
    }
}

// MARK: - Nav Bar

struct AllSpendingNavBar: View {
    let dismiss: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack {
            Button(action: dismiss) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.tfPrimaryContainer)
            }
            Spacer()
            Text("Lịch sử giao dịch")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Spacer()
            // Placeholder để center title
            Color.clear.frame(width: 16, height: 16)
        }
    }
}

// MARK: - Section Header

struct AllSpendingSectionHeader: View {
    let date: Date
    let transactions: [SpendingTransaction]
    @Environment(\.colorScheme) var colorScheme

    private var dayTotal: Double {
        transactions.filter(\.isExpense).reduce(0) { $0 + abs($1.amount) }
    }

    var body: some View {
        HStack {
            Text(date.sectionHeader())
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Spacer()
            Text(date.sectionSubtitle())
                .font(.system(size: 12))
                .foregroundStyle(Color.tfOutline)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
    }
}

// MARK: - Category Filter Chip

struct CategoryFilterChip: View {
    let category: SpendingCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(category.rawValue)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .white : Color.tfOnSurface)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? Color.tfPrimaryContainer : Color(.systemGray5))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - All Spending Row (with swipe-to-delete)

struct AllSpendingRow: View {
    let transaction: SpendingTransaction
    var onTap: (() -> Void)? = nil
    let onDelete: () -> Void
    @Environment(\.colorScheme) var colorScheme
    @State private var offset: CGFloat = 0
    @State private var showDelete = false

    var body: some View {
        ZStack(alignment: .trailing) {
            // Delete button behind
            Button {
                withAnimation(.spring()) { onDelete() }
            } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 70, height: 70)
                    .background(Color.tfError)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .opacity(showDelete ? 1 : 0)

            // Row content
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(transaction.category.lightColor)
                        .frame(width: 46, height: 46)
                    Image(systemName: transaction.category.icon)
                        .font(.system(size: 19))
                        .foregroundStyle(transaction.category.color)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(transaction.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text(transaction.date.timeString())
                            .font(.system(size: 12))
                            .foregroundStyle(Color.tfOutline)
                        Text("•")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.tfOutline)
                        Text(transaction.category.rawValue)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.tfOutline)
                    }
                }

                Spacer()

                Text((transaction.isExpense ? "-" : "+") + abs(transaction.amount).toCurrency())
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(transaction.isExpense ? Color.tfError : Color.tfSuccess)
            }
            .padding(12)
            .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .offset(x: offset)
            .gesture(
                DragGesture()
                    .onChanged { v in
                        if v.translation.width < 0 {
                            offset = max(v.translation.width, -80)
                        } else if showDelete {
                            offset = min(v.translation.width - 80, 0)
                        }
                    }
                    .onEnded { v in
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            if v.translation.width < -40 {
                                offset = -76
                                showDelete = true
                            } else {
                                offset = 0
                                showDelete = false
                            }
                        }
                    }
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.15 : 0.04), radius: 3, x: 0, y: 1)
            .onTapGesture {
                guard offset == 0, let onTap else { return }
                onTap()
            }
        }
    }
}
