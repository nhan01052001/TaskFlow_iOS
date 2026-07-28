import XCTest
@testable import TaskFlow

final class IntentMatcherTests: XCTestCase {
    func testCreateTaskVietnamese() {
        XCTAssertEqual(IntentMatcher.match("thêm việc học bài lúc 8h tối mai").kind, .createTask)
    }

    func testCreateTaskEnglish() {
        XCTAssertEqual(IntentMatcher.match("add task study tomorrow 8pm").kind, .createTask)
    }

    func testCreateSpendingVietnamese() {
        XCTAssertEqual(IntentMatcher.match("chi 50k ăn sáng").kind, .createSpending)
    }

    func testCreateSpendingEnglish() {
        XCTAssertEqual(IntentMatcher.match("spent 50k on breakfast").kind, .createSpending)
    }

    func testQueryTasksToday() {
        XCTAssertEqual(IntentMatcher.match("hôm nay có việc gì").kind, .queryTasksToday)
    }

    func testQueryTasksTodayEnglish() {
        XCTAssertEqual(IntentMatcher.match("what's on today").kind, .queryTasksToday)
    }

    func testQuerySpendingDoesNotFalsePositiveAsCreateSpending() {
        XCTAssertEqual(IntentMatcher.match("tháng này tiêu gì nhiều nhất").kind, .querySpending)
    }

    func testQuerySpendingEnglish() {
        XCTAssertEqual(IntentMatcher.match("how much did i spend today").kind, .querySpending)
    }

    func testQuerySpendingCheckSpendingThisMonthDoesNotFalsePositiveAsCreateSpending() {
        XCTAssertEqual(IntentMatcher.match("Kiểm tra chi tiêu trong tháng").kind, .querySpending)
    }

    func testQueryTasksTodayCheckUnfinishedTasksDoesNotFalsePositiveAsCreateSpending() {
        XCTAssertEqual(IntentMatcher.match("Kiểm tra công việc chưa hoàn thành hôm nay").kind, .queryTasksToday)
    }

    func testCreateSpendingTraKeywordStillWorksOutsideKiemTraContext() {
        XCTAssertEqual(IntentMatcher.match("tôi vừa trả 50k tiền điện").kind, .createSpending)
    }

    func testQuerySpendingStatsThisMonthDoesNotFalsePositiveAsCreateSpending() {
        XCTAssertEqual(IntentMatcher.match("Thống kê chi tiêu tháng này").kind, .querySpending)
    }

    func testCreateSpendingRequiresAnAmountToClassify() {
        // "tiêu " alone is far too generic to safely trust — without an
        // amount in the message this must NOT be treated as a spending
        // creation command (it would otherwise ask "how much did you
        // spend?" for a message that was never trying to log spending).
        XCTAssertNotEqual(IntentMatcher.match("tiêu chí đánh giá công việc là gì").kind, .createSpending)
    }

    func testAdviceDoesNotFalsePositiveAsCreateSpending() {
        XCTAssertEqual(IntentMatcher.match("Phân tích chi tiêu tháng này giúp tôi tiết kiệm hơn").kind, .advice)
    }

    func testAdviceEnglish() {
        XCTAssertEqual(IntentMatcher.match("give me saving tips based on my spending").kind, .advice)
    }

    func testEditTaskVietnamese() {
        XCTAssertEqual(IntentMatcher.match("Chỉnh sửa việc nhận hàng tiktok thành 15h00").kind, .editTask)
    }

    func testEditTaskBareFollowUpWithNoTaskName() {
        XCTAssertEqual(IntentMatcher.match("Thêm độ ưu tiên cao nhé").kind, .editTask)
    }

    func testEditTaskEnglish() {
        XCTAssertEqual(IntentMatcher.match("edit task pick up package to 3pm").kind, .editTask)
    }

    func testEditTaskDoesNotFalsePositiveAsCreateTask() {
        XCTAssertNotEqual(IntentMatcher.match("Chỉnh sửa việc nhận hàng tiktok thành 15h00").kind, .createTask)
    }

    func testFAQMatch() {
        let result = IntentMatcher.match("làm sao để đổi ngôn ngữ")
        XCTAssertEqual(result.kind, .faq)
        XCTAssertNotNil(result.faqEntry)
    }

    func testUnknownFallback() {
        XCTAssertEqual(IntentMatcher.match("xyz random gibberish 123").kind, .unknown)
    }
}
