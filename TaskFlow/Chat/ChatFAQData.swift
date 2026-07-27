import Foundation

struct ChatFAQEntry {
    let keywords: [String]
    let answerVi: String
    let answerEn: String
}

enum ChatFAQData {
    static let entries: [ChatFAQEntry] = [
        ChatFAQEntry(
            keywords: ["đổi ngôn ngữ", "chuyển ngôn ngữ", "change language", "switch language"],
            answerVi: "Bạn vào tab Hồ sơ > Cài đặt > Ngôn ngữ để đổi giữa Tiếng Việt và English nhé.",
            answerEn: "Go to the Profile tab > Settings > Language to switch between Vietnamese and English."
        ),
        ChatFAQEntry(
            keywords: ["chế độ tối", "dark mode"],
            answerVi: "Bạn vào tab Hồ sơ > Cài đặt và bật Chế độ tối nhé.",
            answerEn: "Go to the Profile tab > Settings and toggle Dark Mode."
        ),
        ChatFAQEntry(
            keywords: ["thông báo", "nhắc nhở", "notification", "reminder"],
            answerVi: "TaskFlow tự động nhắc bạn trước giờ làm việc theo thời gian bạn chọn trong Hồ sơ > Cài đặt > Nhắc nhở.",
            answerEn: "TaskFlow reminds you before a task's time based on the offset you set in Profile > Settings > Reminder."
        ),
        ChatFAQEntry(
            keywords: ["xuất dữ liệu", "sao lưu", "export", "backup"],
            answerVi: "Bạn vào tab Hồ sơ > Xuất công việc để lưu dữ liệu ra file JSON.",
            answerEn: "Go to the Profile tab > Export Tasks to save your data as a JSON file."
        ),
        ChatFAQEntry(
            keywords: ["danh mục", "category", "categories"],
            answerVi: "Bạn có thể thêm danh mục công việc riêng ở tab Hồ sơ > Quản lý danh mục.",
            answerEn: "You can add your own task categories from the Profile tab > Manage Categories."
        ),
    ]
}
