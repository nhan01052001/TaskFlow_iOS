import XCTest
@testable import TaskFlow

final class CategoryMatcherTests: XCTestCase {
    func testMatchesTaskCategoryVietnamese() {
        let result = CategoryMatcher.match(text: "thêm việc học bài", in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        XCTAssertEqual(result, "Học tập")
    }

    func testMatchesTaskCategoryEnglish() {
        let result = CategoryMatcher.match(text: "add task study tomorrow", in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        XCTAssertEqual(result, "Học tập")
    }

    func testFallsBackToDefaultTaskCategory() {
        let result = CategoryMatcher.match(text: "thêm việc gọi điện cho khách", in: ChatCategoryData.taskCategoryAliases, default: "Công việc")
        XCTAssertEqual(result, "Công việc")
    }

    func testMatchesSpendingCategoryFood() {
        let result = CategoryMatcher.match(text: "chi 50k ăn sáng", in: ChatCategoryData.spendingCategoryAliases, default: SpendingCategory.other.rawValue)
        XCTAssertEqual(result, SpendingCategory.food.rawValue)
    }

    func testMatchesSpendingCategoryTransportEnglish() {
        let result = CategoryMatcher.match(text: "spent 50k on grab", in: ChatCategoryData.spendingCategoryAliases, default: SpendingCategory.other.rawValue)
        XCTAssertEqual(result, SpendingCategory.transport.rawValue)
    }
}
