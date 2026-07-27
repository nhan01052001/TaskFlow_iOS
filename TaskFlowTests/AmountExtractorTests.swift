import XCTest
@testable import TaskFlow

final class AmountExtractorTests: XCTestCase {
    func testPlainDigits() {
        XCTAssertEqual(AmountExtractor.extract(from: "chi 50000 ăn sáng"), 50000)
    }

    func testDottedThousands() {
        XCTAssertEqual(AmountExtractor.extract(from: "chi 50.000 ăn sáng"), 50000)
    }

    func testKSuffix() {
        XCTAssertEqual(AmountExtractor.extract(from: "chi 50k ăn sáng"), 50000)
    }

    func testTrieuSuffix() {
        XCTAssertEqual(AmountExtractor.extract(from: "mua đồ hết 1.5tr"), 1_500_000)
    }

    func testDollarPrefix() {
        XCTAssertEqual(AmountExtractor.extract(from: "spent $50 on lunch"), 50)
    }

    func testNoAmountReturnsNil() {
        XCTAssertNil(AmountExtractor.extract(from: "hôm nay có việc gì"))
    }
}
