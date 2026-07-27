import SwiftUI

struct AddTaskView: View {
    @ObservedObject var viewModel: TaskViewModel
    @Binding var isPresented: Bool
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    @State private var showDatePicker = false
    @State private var showTimePicker = false
    @State private var selectedTime: Date = Date()

    @EnvironmentObject var categoryManager: CategoryManager

    private var strings: AppStrings { localization.strings }

    private let priorityEntries: [(key: String, color: Color)] = [
        ("Thấp", Color.tfSuccess),
        ("Trung bình", Color.tfWarning),
        ("Cao", Color.tfError)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Form card
                    VStack(spacing: 0) {
                        // Title
                        VStack(alignment: .leading, spacing: 6) {
                            Text(strings.taskTitle)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.6) : Color.tfOutline)
                            TextField(strings.taskTitlePlaceholder, text: $viewModel.formTitle)
                                .font(.system(size: 16))
                                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                                .tint(Color.tfPrimaryContainer)
                                .padding(12)
                                .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .padding()

                        Divider()

                        // Category
                        VStack(alignment: .leading, spacing: 10) {
                            Text(strings.taskCategory)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.6) : Color.tfOutline)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(categoryManager.all) { cat in
                                        Button {
                                            viewModel.formCategory = cat.key
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: cat.icon)
                                                    .font(.caption)
                                                Text(strings.localizedCategory(cat.key))
                                                    .font(.system(size: 14))
                                                    .lineLimit(1)
                                            }
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(viewModel.formCategory == cat.key ? cat.color : (colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5)))
                                            .foregroundStyle(viewModel.formCategory == cat.key ? .white : (colorScheme == .dark ? Color.white.opacity(0.8) : Color.tfOnSurface))
                                            .clipShape(Capsule())
                                            .overlay(
                                                Capsule()
                                                    .stroke(viewModel.formCategory == cat.key ? Color.clear : Color.tfOutline.opacity(0.2), lineWidth: 1)
                                            )
                                        }
                                    }
                                }
                            }
                        }
                        .padding()

                        Divider()

                        // Priority
                        VStack(alignment: .leading, spacing: 10) {
                            Text(strings.taskPriority)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.6) : Color.tfOutline)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(priorityEntries, id: \.key) { entry in
                                        Button {
                                            viewModel.formPriority = entry.key
                                        } label: {
                                            Text(strings.localizedPriority(entry.key))
                                                .font(.system(size: 14))
                                                .lineLimit(1)
                                                .fixedSize()
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 8)
                                                .background(viewModel.formPriority == entry.key ? entry.color.opacity(0.15) : (colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5)))
                                                .foregroundStyle(viewModel.formPriority == entry.key ? entry.color : (colorScheme == .dark ? Color.white.opacity(0.8) : Color.tfOnSurface))
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(viewModel.formPriority == entry.key ? entry.color : Color.tfOutline.opacity(0.2), lineWidth: viewModel.formPriority == entry.key ? 1.5 : 1)
                                                )
                                        }
                                    }
                                }
                            }
                        }
                        .padding()

                        Divider()

                        // Date & Time
                        HStack(spacing: 12) {
                            Button {
                                showDatePicker = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "calendar")
                                        .foregroundStyle(Color.tfPrimaryContainer)
                                    Text(viewModel.formDate.formatted(as: "dd/MM/yyyy"))
                                        .font(.system(size: 14))
                                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity)
                                .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Button {
                                if !viewModel.formTime.isEmpty {
                                    let parts = viewModel.formTime.split(separator: ":").compactMap { Int($0) }
                                    if parts.count == 2 {
                                        var comps = DateComponents()
                                        comps.hour = parts[0]
                                        comps.minute = parts[1]
                                        selectedTime = Calendar.current.date(from: comps) ?? Date()
                                    }
                                }
                                showTimePicker = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "clock")
                                        .foregroundStyle(Color.tfPrimaryContainer)
                                    Text(viewModel.formTime.isEmpty ? strings.taskTime : viewModel.formTime)
                                        .font(.system(size: 14))
                                        .foregroundStyle(viewModel.formTime.isEmpty ? Color.tfOutline : (colorScheme == .dark ? .white : Color.tfOnSurface))
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity)
                                .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .padding()

                        Divider()

                        // Notes
                        VStack(alignment: .leading, spacing: 6) {
                            Text(strings.taskNotes)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.6) : Color.tfOutline)
                            TextField(strings.taskNotesPlaceholder, text: $viewModel.formNotes, axis: .vertical)
                                .font(.system(size: 15))
                                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                                .tint(Color.tfPrimaryContainer)
                                .lineLimit(4...8)
                                .padding(12)
                                .background(colorScheme == .dark ? Color.tfSurfaceVariantDark : Color.tfSurfaceVariant.opacity(0.5))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .padding()
                    }
                    .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 2)

                    Text(strings.quote)
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(Color.tfOutline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    HStack(spacing: 12) {
                        Button(strings.cancel) {
                            isPresented = false
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.tfSurfaceVariant.opacity(0.5))
                        .foregroundStyle(Color.tfOnSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Button(strings.save) {
                            viewModel.saveTask()
                            isPresented = false
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(viewModel.formTitle.isEmpty ? Color.gray.opacity(0.3) : Color.tfPrimaryContainer)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .disabled(viewModel.formTitle.isEmpty)
                    }

                    Color.clear.frame(height: 20)
                }
                .padding()
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture { hideKeyboard() }
            .navigationTitle(viewModel.editingTask != nil ? strings.editTask : strings.addTask)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        isPresented = false
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(Color.tfOutline)
                    }
                }
            }
            .sheet(isPresented: $showDatePicker) {
                DatePickerSheet(selectedDate: $viewModel.formDate, strings: strings)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showTimePicker) {
                NativeTimePickerSheet(selectedTime: $selectedTime, strings: strings) {
                    let cal = Calendar.current
                    let h = cal.component(.hour, from: selectedTime)
                    let m = cal.component(.minute, from: selectedTime)
                    viewModel.formTime = String(format: "%02d:%02d", h, m)
                }
                .presentationDetents([.height(360)])
            }
        }
    }
}

struct DatePickerSheet: View {
    @Binding var selectedDate: Date
    let strings: AppStrings
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 36, height: 4)
                .padding(.top, 8)

            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .tint(Color.tfPrimaryContainer)
                .padding(.horizontal)

            Button(strings.confirm) {
                dismiss()
            }
            .primaryButton()
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.white)
    }
}

struct NativeTimePickerSheet: View {
    @Binding var selectedTime: Date
    let strings: AppStrings
    let onConfirm: () -> Void
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 36, height: 4)
                .padding(.top, 8)

            Text(strings.selectTime)
                .font(.system(size: 18, weight: .bold))

            DatePicker("", selection: $selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden()
                .tint(Color.tfPrimaryContainer)

            Button(strings.confirm) {
                onConfirm()
                dismiss()
            }
            .primaryButton()
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.white)
    }
}
