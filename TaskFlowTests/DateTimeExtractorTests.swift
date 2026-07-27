import XCTest
@testable import TaskFlow

final class DateTimeExtractorTests: XCTestCase {
    private let reference = Date.from(year: 2026, month: 7, day: 27)!

    func testDefaultsToToday() {
        let result = DateTimeExtractor.extract(from: "học bài", referenceDate: reference)
        XCTAssertTrue(result.date.isSameDay(as: reference))
        XCTAssertEqual(result.timeStr, "")
    }

    func testTomorrowKeyword() {
        let result = DateTimeExtractor.extract(from: "học bài ngày mai", referenceDate: reference)
        let expected = Calendar.current.date(byAdding: .day, value: 1, to: reference.startOfDay)!
        XCTAssertTrue(result.date.isSameDay(as: expected))
    }

    func testDayAfterTomorrowKeyword() {
        let result = DateTimeExtractor.extract(from: "học bài ngày mốt", referenceDate: reference)
        let expected = Calendar.current.date(byAdding: .day, value: 2, to: reference.startOfDay)!
        XCTAssertTrue(result.date.isSameDay(as: expected))
    }

    func testEnglishTomorrow() {
        let result = DateTimeExtractor.extract(from: "study tomorrow", referenceDate: reference)
        let expected = Calendar.current.date(byAdding: .day, value: 1, to: reference.startOfDay)!
        XCTAssertTrue(result.date.isSameDay(as: expected))
    }

    func testEveningTimeVietnamese() {
        let result = DateTimeExtractor.extract(from: "học bài lúc 8h tối", referenceDate: reference)
        XCTAssertEqual(result.timeStr, "20:00")
    }

    func testPMSuffixEnglish() {
        let result = DateTimeExtractor.extract(from: "study at 8pm", referenceDate: reference)
        XCTAssertEqual(result.timeStr, "20:00")
    }

    func test24HourColonFormat() {
        let result = DateTimeExtractor.extract(from: "họp lúc 20:30", referenceDate: reference)
        XCTAssertEqual(result.timeStr, "20:30")
    }

    func testEmailWordDoesNotTriggerTomorrow() {
        let result = DateTimeExtractor.extract(from: "thêm việc gửi email cho sếp", referenceDate: reference)
        XCTAssertTrue(result.date.isSameDay(as: reference))
    }
}
