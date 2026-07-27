import SwiftUI

struct CalendarView: View {
    @ObservedObject var viewModel: TaskViewModel
    @Binding var showAddTask: Bool
    @Binding var showNotifications: Bool
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    @State private var currentYear: Int = Calendar.current.component(.year, from: Date())
    @State private var currentMonth: Int = Calendar.current.component(.month, from: Date())

    private var strings: AppStrings { localization.strings }

    private var daysInCurrentMonth: Int {
        let components = DateComponents(year: currentYear, month: currentMonth)
        let date = Calendar.current.date(from: components)!
        return date.daysInMonth()
    }

    private var firstWeekdayOffset: Int {
        let components = DateComponents(year: currentYear, month: currentMonth)
        let date = Calendar.current.date(from: components)!
        return date.firstWeekdayOfMonth()
    }

    private func hasTasks(day: Int) -> Bool {
        guard let date = Date.from(year: currentYear, month: currentMonth, day: day) else { return false }
        return viewModel.allTasks.contains { $0.dueDate.isSameDay(as: date) }
    }

    private func categoryForDay(day: Int) -> String? {
        guard let date = Date.from(year: currentYear, month: currentMonth, day: day) else { return nil }
        return viewModel.allTasks.first(where: { $0.dueDate.isSameDay(as: date) })?.category
    }

    private func isSelected(day: Int) -> Bool {
        guard let date = Date.from(year: currentYear, month: currentMonth, day: day) else { return false }
        return date.isSameDay(as: viewModel.selectedCalendarDate)
    }

    private func isToday(day: Int) -> Bool {
        guard let date = Date.from(year: currentYear, month: currentMonth, day: day) else { return false }
        return date.isSameDay(as: Date())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    HStack {
                        Text(strings.calendarTitle)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                        Spacer()
                        Button { showNotifications = true } label: {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.tfPrimaryContainer)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 16)

                    // Calendar card
                    VStack(spacing: 12) {
                        // Month navigation
                        HStack {
                            Button {
                                withAnimation {
                                    currentMonth -= 1
                                    if currentMonth < 1 { currentMonth = 12; currentYear -= 1 }
                                }
                            } label: {
                                Image(systemName: "chevron.left")
                                    .foregroundStyle(Color.tfPrimaryContainer)
                                    .padding(8)
                            }

                            Spacer()

                            Text("\(strings.months[currentMonth - 1]) \(currentYear)")
                                .font(.system(size: 16, weight: .semibold))

                            Spacer()

                            Button {
                                withAnimation {
                                    currentMonth += 1
                                    if currentMonth > 12 { currentMonth = 1; currentYear += 1 }
                                }
                            } label: {
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(Color.tfPrimaryContainer)
                                    .padding(8)
                            }
                        }

                        // Weekday headers
                        HStack(spacing: 0) {
                            ForEach(0..<7) { i in
                                Text(strings.weekdays[i])
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(i == 6 ? Color.red : Color.tfOutline)
                                    .frame(maxWidth: .infinity)
                            }
                        }

                        // Days grid
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                            // Empty cells before first day
                            ForEach(0..<firstWeekdayOffset, id: \.self) { _ in
                                Color.clear.frame(height: 44)
                            }

                            // Day cells
                            ForEach(1...daysInCurrentMonth, id: \.self) { day in
                                CalendarDayCell(
                                    day: day,
                                    isSelected: isSelected(day: day),
                                    isToday: isToday(day: day),
                                    hasTask: hasTasks(day: day),
                                    taskCategory: categoryForDay(day: day),
                                    weekdayIndex: (firstWeekdayOffset + day - 1) % 7
                                )
                                .onTapGesture {
                                    if let date = Date.from(year: currentYear, month: currentMonth, day: day) {
                                        withAnimation {
                                            viewModel.selectedCalendarDate = date.startOfDay
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)

                    // Selected date tasks
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(strings.tasksOnDate(
                                viewModel.selectedCalendarDate.dayInt,
                                viewModel.selectedCalendarDate.monthInt,
                                viewModel.selectedCalendarDate.yearInt
                            ))
                            .font(.system(size: 15, weight: .semibold))

                            Spacer()

                            if !viewModel.calendarTasks.isEmpty {
                                Text("\(viewModel.calendarTasks.count)")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.tfPrimaryContainer.opacity(0.15))
                                    .foregroundStyle(Color.tfPrimaryContainer)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal)

                        if viewModel.calendarTasks.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "calendar.badge.exclamationmark")
                                    .font(.system(size: 36))
                                    .foregroundStyle(Color.tfOutline.opacity(0.3))
                                Text(strings.noTasks)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.tfOutline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        } else {
                            ForEach(viewModel.calendarTasks) { task in
                                CalendarTaskRow(task: task, onToggle: {
                                    viewModel.toggleCompletion(task)
                                })
                                .padding(.horizontal)
                            }
                        }
                    }

                    Color.clear.frame(height: 80)
                }
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationBarHidden(true)
            .overlay(alignment: .bottomTrailing) {
                Button {
                    viewModel.resetForm()
                    viewModel.formDate = viewModel.selectedCalendarDate
                    showAddTask = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.tfPrimaryContainer)
                        .clipShape(Circle())
                        .shadow(color: Color.tfPrimaryContainer.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 90)
            }
        }
    }
}

struct CalendarDayCell: View {
    let day: Int
    let isSelected: Bool
    let isToday: Bool
    let hasTask: Bool
    let taskCategory: String?
    let weekdayIndex: Int

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                if isSelected {
                    Circle()
                        .fill(Color.tfPrimaryContainer)
                        .frame(width: 36, height: 36)
                } else if isToday {
                    Circle()
                        .stroke(Color.tfPrimaryContainer, lineWidth: 1.5)
                        .frame(width: 36, height: 36)
                }

                Text("\(day)")
                    .font(.system(size: 14, weight: isSelected || isToday ? .bold : .regular))
                    .foregroundStyle(
                        isSelected ? .white :
                        weekdayIndex == 6 ? Color.red :
                        isToday ? Color.tfPrimaryContainer :
                        Color.primary
                    )
            }

            if hasTask, let cat = taskCategory {
                Circle()
                    .fill(AppTheme.categoryColor(cat))
                    .frame(width: 4, height: 4)
            } else {
                Color.clear.frame(width: 4, height: 4)
            }
        }
        .frame(height: 48)
    }
}

struct CalendarTaskRow: View {
    let task: Task
    let onToggle: () -> Void
    @EnvironmentObject var localization: LocalizationManager
    @EnvironmentObject var categoryManager: CategoryManager
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .strokeBorder(task.isCompleted ? Color.tfPrimaryContainer : Color.tfOutline, lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                    if task.isCompleted {
                        Circle()
                            .fill(Color.tfPrimaryContainer)
                            .frame(width: 22, height: 22)
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 14))
                    .strikethrough(task.isCompleted)
                    .foregroundStyle(task.isCompleted ? Color.tfOutline : (colorScheme == .dark ? .white : Color.tfOnSurface))
                if !task.timeStr.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "clock").font(.caption2)
                        Text(task.timeStr).font(.caption)
                    }
                    .foregroundStyle(Color.tfOutline)
                }
            }

            Spacer()

            Text(strings.localizedCategory(task.category))
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(categoryManager.lightColor(for: task.category))
                .foregroundStyle(categoryManager.color(for: task.category))
                .clipShape(Capsule())
        }
        .padding(12)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 1)
    }
}
