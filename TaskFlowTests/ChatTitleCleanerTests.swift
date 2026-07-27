import XCTest
@testable import TaskFlow

final class ChatTitleCleanerTests: XCTestCase {
    func testStripsTriggerAndDateTimePhrases() {
        XCTAssertEqual(ChatTitleCleaner.clean("thêm việc học bài lúc 8h tối mai"), "học bài")
    }

    func testStripsEnglishTriggerAndDateTimePhrases() {
        XCTAssertEqual(ChatTitleCleaner.clean("add task study tomorrow 8pm"), "study")
    }

    func testLeavesPlainTitleUntouched() {
        XCTAssertEqual(ChatTitleCleaner.clean("thêm việc gọi điện cho khách"), "gọi điện cho khách")
    }
}
