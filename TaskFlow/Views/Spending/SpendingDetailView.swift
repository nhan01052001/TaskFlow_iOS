import SwiftUI

// MARK: - SpendingDetailView

struct SpendingDetailView: View {
    let transaction: SpendingTransaction
    @ObservedObject var viewModel: SpendingViewModel
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss

    @State private var showEditSheet = false
    @State private var showDeleteAlert = false

    /// Luôn đọc dữ liệu mới nhất từ viewModel theo ID.
    /// Fallback về bản gốc nếu giao dịch bị xóa.
    private var current: SpendingTransaction {
        viewModel.transactions.first { $0.id == transaction.id } ?? transaction
    }

    var body: some View {
        VStack(spacing: 0) {
            navBar

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    summaryCard
                    detailsCard
                    Color.clear.frame(height: 40)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color(hex: "#EEEEF8"))
        .navigationBarHidden(true)
        .sheet(isPresented: $showEditSheet) {
            AddSpendingView(
                viewModel: viewModel,
                isPresented: $showEditSheet,
                editingTransaction: current
            )
        }
        .alert("Xóa giao dịch", isPresented: $showDeleteAlert) {
            Button("Xóa", role: .destructive) {
                viewModel.deleteTransaction(current)
                dismiss()
            }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Bạn có chắc muốn xóa giao dịch này không?")
        }
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.tfPrimaryContainer)
            }

            Spacer()

            Text("Chi tiết giao dịch")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)

            Spacer()

            HStack(spacing: 20) {
                Button { showEditSheet = true } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.tfOutline)
                }
                Button { showDeleteAlert = true } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.tfError)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
    }

    // MARK: - Summary Card

    private var summaryCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(current.category.lightColor)
                    .frame(width: 72, height: 72)
                Image(systemName: current.category.icon)
                    .font(.system(size: 30))
                    .foregroundStyle(current.category.color)
            }

            Text(current.category.rawValue)
                .font(.system(size: 15))
                .foregroundStyle(Color.tfOutline)

            Text((current.isExpense ? "- " : "+ ") + abs(current.amount).toCurrency())
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(current.isExpense ? Color.tfError : Color.tfSuccess)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - Details Card

    private var detailsCard: some View {
        VStack(spacing: 0) {
            TxDetailRow(
                icon: "rectangle.3.group",
                label: "Loại giao dịch",
                value: current.isExpense ? "Chi tiêu" : "Thu nhập"
            )

            Divider().padding(.leading, 54)

            TxDetailRow(
                icon: "tag",
                label: "Danh mục",
                value: current.category.rawValue
            )

            Divider().padding(.leading, 54)

            TxDetailRow(
                icon: "calendar",
                label: "Ngày",
                value: current.date.formatted(as: "dd/MM/yyyy")
            )

            Divider().padding(.leading, 54)

            TxDetailRow(
                icon: "clock",
                label: "Giờ",
                value: current.date.timeString()
            )

            if !current.note.isEmpty {
                Divider().padding(.leading, 54)
                TxNoteRow(note: current.note)
            }
        }
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.2 : 0.05), radius: 8, x: 0, y: 2)
    }
}

// MARK: - TxDetailRow

private struct TxDetailRow: View {
    let icon: String
    let label: String
    let value: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(Color.tfOutline)
                .frame(width: 24)

            Text(label)
                .font(.system(size: 15))
                .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.7) : Color.tfOnSurfaceVariant)

            Spacer()

            Text(value)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }
}

// MARK: - TxNoteRow

private struct TxNoteRow: View {
    let note: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 14) {
                Image(systemName: "text.alignleft")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.tfOutline)
                    .frame(width: 24)

                Text("Ghi chú")
                    .font(.system(size: 15))
                    .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.7) : Color.tfOnSurfaceVariant)

                Spacer()
            }

            Text(note)
                .font(.system(size: 14))
                .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.85) : Color.tfOnSurface)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 38)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }
}
