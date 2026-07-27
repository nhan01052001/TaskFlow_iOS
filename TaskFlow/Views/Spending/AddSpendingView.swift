import SwiftUI

// MARK: - AddSpendingView

struct AddSpendingView: View {
    @ObservedObject var viewModel: SpendingViewModel
    @Binding var isPresented: Bool
    var editingTransaction: SpendingTransaction? = nil
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    // ── Form state ──
    @State private var isExpense: Bool
    @State private var amountText: String
    @State private var selectedCategory: SpendingCategory
    @State private var selectedDate: Date
    @State private var selectedTime: Date
    @State private var note: String

    init(viewModel: SpendingViewModel, isPresented: Binding<Bool>, editingTransaction: SpendingTransaction? = nil) {
        self.viewModel = viewModel
        self._isPresented = isPresented
        self.editingTransaction = editingTransaction

        if let tx = editingTransaction {
            self._isExpense = State(initialValue: tx.isExpense)
            let fmt = NumberFormatter()
            fmt.groupingSeparator = "."
            fmt.numberStyle = .decimal
            let amtStr = fmt.string(from: NSNumber(value: Int(abs(tx.amount)))) ?? ""
            self._amountText = State(initialValue: amtStr)
            self._selectedCategory = State(initialValue: tx.category)
            self._selectedDate = State(initialValue: tx.date)
            self._selectedTime = State(initialValue: tx.date)
            self._note = State(initialValue: tx.note)
        } else {
            self._isExpense = State(initialValue: true)
            self._amountText = State(initialValue: "")
            self._selectedCategory = State(initialValue: .food)
            self._selectedDate = State(initialValue: Date())
            self._selectedTime = State(initialValue: Date())
            self._note = State(initialValue: "")
        }
    }

    // ── Picker sheets ──
    @State private var showDatePicker = false
    @State private var showTimePicker = false

    // ── Focus ──
    @FocusState private var amountFocused: Bool
    @FocusState private var noteFocused: Bool

    // ── Computed ──
    private var amount: Double {
        Double(amountText.replacingOccurrences(of: ".", with: "")) ?? 0
    }
    private var canSave: Bool { amount > 0 }

    /// Gộp date + time thành 1 Date
    private var combinedDate: Date {
        let cal = Calendar.current
        let dComps = cal.dateComponents([.year, .month, .day], from: selectedDate)
        let tComps = cal.dateComponents([.hour, .minute], from: selectedTime)
        var merged = DateComponents()
        merged.year   = dComps.year
        merged.month  = dComps.month
        merged.day    = dComps.day
        merged.hour   = tComps.hour
        merged.minute = tComps.minute
        return cal.date(from: merged) ?? selectedDate
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                navBar

                Divider()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {

                        // 1. Loại giao dịch
                        typeToggle

                        // 2. Số tiền
                        amountSection

                        // 3. Danh mục
                        categorySection

                        // 4. Ngày & Giờ
                        dateTimeSection

                        // 5. Ghi chú
                        noteSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 120)
                }
                .scrollDismissesKeyboard(.interactively)

                saveButton
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationBarHidden(true)
            .sheet(isPresented: $showDatePicker) {
                DatePickerSheet(selectedDate: $selectedDate, strings: strings)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showTimePicker) {
                NativeTimePickerSheet(
                    selectedTime: $selectedTime,
                    strings: strings,
                    onConfirm: {}
                )
                .presentationDetents([.height(360)])
            }
        }
        .onAppear { amountFocused = true }
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        HStack {
            Button { isPresented = false } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.tfOutline)
            }
            Spacer()
            Text(editingTransaction != nil
                 ? (isExpense ? "Sửa chi tiêu" : "Sửa thu nhập")
                 : (isExpense ? "Thêm chi tiêu" : "Thêm thu nhập"))
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Spacer()
            Color.clear.frame(width: 22, height: 22)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
    }

    // MARK: - 1. Type Toggle (Chi / Thu)

    private var typeToggle: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("LOẠI GIAO DỊCH")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.tfOutline)
                .tracking(0.8)

            HStack(spacing: 0) {
                ForEach([(true, "Chi tiêu", "minus.circle.fill", Color.tfError),
                         (false, "Thu nhập", "plus.circle.fill", Color.tfSuccess)],
                        id: \.0) { (isExp, label, icon, color) in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isExpense = isExp
                            // Reset category về mặc định phù hợp
                            if isExp { selectedCategory = .food }
                            else     { selectedCategory = .income }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: icon)
                                .font(.system(size: 14))
                            Text(label)
                                .font(.system(size: 14, weight: isExpense == isExp ? .semibold : .regular))
                        }
                        .foregroundStyle(isExpense == isExp ? .white : Color.tfOutline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            isExpense == isExp
                            ? color
                            : Color.clear
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color(.systemGray5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - 2. Amount Section

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SỐ TIỀN")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.tfOutline)
                .tracking(0.8)

            // Toàn bộ row là vùng tap để focus
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                // Labels bên trái: tap vào cũng focus TextField
                Button { amountFocused = true } label: {
                    HStack(spacing: 8) {
                        Text(isExpense ? "−" : "+")
                            .font(.system(size: 28, weight: .bold))
                        Text("VND")
                            .font(.system(size: 20, weight: .bold))
                    }
                    .foregroundStyle(isExpense ? Color.tfError : Color.tfSuccess)
                }
                .buttonStyle(.plain)

                TextField("0", text: $amountText)
                    .font(.system(size: 32, weight: .bold))
                    .keyboardType(.numberPad)
                    .focused($amountFocused)
                    .tint(isExpense ? Color.tfError : Color.tfSuccess)
                    .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    .frame(maxWidth: .infinity)
                    .onChange(of: amountText) { val in
                        let digits = val
                            .replacingOccurrences(of: ".", with: "")
                            .filter(\.isNumber)
                        let stripped = String(digits.drop(while: { $0 == "0" }))
                        if let n = Int(stripped), !stripped.isEmpty {
                            let fmt = NumberFormatter()
                            fmt.groupingSeparator = "."
                            fmt.numberStyle = .decimal
                            amountText = fmt.string(from: NSNumber(value: n)) ?? stripped
                        } else {
                            amountText = ""
                        }
                    }
            }

            // Underline animated
            Rectangle()
                .fill(amountFocused
                      ? (isExpense ? Color.tfError : Color.tfSuccess)
                      : Color.tfSurfaceVariant)
                .frame(height: amountFocused ? 2 : 1)
                .animation(.easeInOut(duration: 0.2), value: amountFocused)
        }
    }

    // MARK: - 3. Category Section

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DANH MỤC")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.tfOutline)
                .tracking(0.8)

            let cats: [SpendingCategory] = isExpense
                ? [.food, .transport, .shopping, .bills, .other]
                : [.income]

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5),
                spacing: 14
            ) {
                ForEach(cats) { cat in
                    SpendingCategoryItem(
                        category: cat,
                        isSelected: selectedCategory == cat
                    ) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            selectedCategory = cat
                        }
                    }
                }
            }
        }
    }

    // MARK: - 4. Date & Time Section (giống AddTaskView)

    private var dateTimeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("THỜI GIAN")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.tfOutline)
                .tracking(0.8)

            HStack(spacing: 12) {
                // Nút chọn ngày
                Button { showDatePicker = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .foregroundStyle(Color.tfPrimaryContainer)
                        Text(selectedDate.formatted(as: "dd/MM/yyyy"))
                            .font(.system(size: 14))
                            .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                // Nút chọn giờ
                Button { showTimePicker = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "clock")
                            .foregroundStyle(Color.tfPrimaryContainer)
                        Text(selectedTime.formatted(as: "HH:mm"))
                            .font(.system(size: 14))
                            .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 5. Note Section

    private var noteSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("GHI CHÚ")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.tfOutline)
                .tracking(0.8)

            TextField("Nhập nội dung chi tiêu...", text: $note, axis: .vertical)
                .font(.system(size: 15))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                .tint(Color.tfPrimaryContainer)
                .lineLimit(3...6)
                .focused($noteFocused)
                .padding(12)
                .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        VStack(spacing: 0) {
            Divider().opacity(0.3)
            Button {
                let finalAmount = isExpense ? -amount : amount
                let title = note.trimmingCharacters(in: .whitespaces).isEmpty
                    ? selectedCategory.rawValue
                    : String(note.prefix(60))
                if let editing = editingTransaction {
                    editing.title = title
                    editing.amount = finalAmount
                    editing.category = selectedCategory
                    editing.date = combinedDate
                    editing.note = note
                    viewModel.updateTransaction(editing)
                } else {
                    viewModel.addTransaction(SpendingTransaction(
                        title: title, amount: finalAmount,
                        category: selectedCategory, date: combinedDate, note: note
                    ))
                }
                isPresented = false
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                    Text(isExpense ? "Lưu chi tiêu" : "Lưu thu nhập")
                        .font(.system(size: 17, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    canSave
                    ? (isExpense ? Color.tfPrimaryContainer : Color.tfSuccess)
                    : Color.tfOutline.opacity(0.35)
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .disabled(!canSave)
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
        }
    }
}

// MARK: - Category Item

struct SpendingCategoryItem: View {
    let category: SpendingCategory
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(isSelected
                              ? category.color
                              : (colorScheme == .dark ? Color.tfSurfaceVariantDark : Color(.systemGray6)))
                        .frame(width: 52, height: 52)

                    Image(systemName: category.icon)
                        .font(.system(size: 20))
                        .foregroundStyle(isSelected ? .white : Color.tfOnSurface.opacity(0.65))
                }

                Text(category.rawValue)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? category.color : Color.tfOutline)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .buttonStyle(.plain)
    }
}
