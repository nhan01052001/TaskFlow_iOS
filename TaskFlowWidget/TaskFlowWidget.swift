import WidgetKit
import SwiftUI

// MARK: - Shared Data Model

struct WidgetTaskData: Codable, Identifiable {
    var id: String
    var title: String
    var isCompleted: Bool
    var timeStr: String
}

private let appGroupID = "group.KC4AHW89F6.taskflow"
private let widgetTasksKey = "widget_tasks"

private func loadWidgetTasks() -> [WidgetTaskData] {
    guard let defaults = UserDefaults(suiteName: appGroupID),
          let data = defaults.data(forKey: widgetTasksKey),
          let tasks = try? JSONDecoder().decode([WidgetTaskData].self, from: data)
    else { return [] }
    return tasks
}

// MARK: - Timeline Entry

struct TaskEntry: TimelineEntry {
    let date: Date
    let tasks: [WidgetTaskData]
}

// MARK: - Timeline Provider

struct TaskTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> TaskEntry {
        TaskEntry(date: .now, tasks: [
            WidgetTaskData(id: "1", title: "Gửi báo cáo tuần",        isCompleted: true,  timeStr: "09:00"),
            WidgetTaskData(id: "2", title: "Họp team thiết kế UI/UX", isCompleted: false, timeStr: "14:30"),
            WidgetTaskData(id: "3", title: "Review code PR #42",       isCompleted: false, timeStr: "16:00"),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (TaskEntry) -> Void) {
        let tasks = context.isPreview ? placeholder(in: context).tasks : loadWidgetTasks()
        completion(TaskEntry(date: .now, tasks: tasks))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TaskEntry>) -> Void) {
        let entry = TaskEntry(date: .now, tasks: loadWidgetTasks())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

// MARK: - Hex Color Helper

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double( int        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

private let tfBlue    = Color(hex: "2563eb")
private let tfSuccess = Color(hex: "15803d")

// MARK: - Task Row

struct TaskWidgetRow: View {
    let task: WidgetTaskData

    var body: some View {
        if task.isCompleted {
            completedRow
        } else {
            incompleteRow
        }
    }

    private var completedRow: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(tfSuccess)
                    .frame(width: 26, height: 26)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
            }

            Text(task.title)
                .font(.system(size: 14))
                .strikethrough(true, color: .secondary)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer()

            if !task.timeStr.isEmpty {
                Text(task.timeStr)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
    }

    private var incompleteRow: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.secondary.opacity(0.35), lineWidth: 1.5)
                .frame(width: 26, height: 26)

            Text(task.title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer()

            if !task.timeStr.isEmpty {
                Text(task.timeStr)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tfBlue)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.04), radius: 3, x: 0, y: 1)
    }
}

// MARK: - Widget View

struct TaskFlowWidgetView: View {
    var entry: TaskEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(tfBlue)

                Text("Việc hôm nay")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.primary)

                Spacer()

                Link(destination: URL(string: "taskflow://addtask")!) {
                    ZStack {
                        Circle()
                            .fill(tfBlue)
                            .frame(width: 34, height: 34)
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // Tasks
            VStack(spacing: 6) {
                if entry.tasks.isEmpty {
                    HStack {
                        Text("Không có công việc hôm nay 🎉")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                } else {
                    ForEach(Array(entry.tasks.prefix(3))) { task in
                        TaskWidgetRow(task: task)
                    }
                }
            }
            .padding(.horizontal, 12)

            Spacer()

            // Footer
            HStack {
                Spacer()
                Text("TASKFLOW")
                    .font(.system(size: 9, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(.secondary.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
    }
}

// MARK: - Widget

@main
struct TaskFlowWidget: Widget {
    let kind = "TaskFlowWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TaskTimelineProvider()) { entry in
            TaskFlowWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Việc hôm nay")
        .description("Xem danh sách công việc hôm nay.")
        .supportedFamilies([.systemMedium])
    }
}
