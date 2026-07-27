import XCTest
@testable import TaskFlow

final class TextNormalizerTests: XCTestCase {
    func testNormalizeLowercasesAndTrims() {
        XCTAssertEqual(TextNormalizer.normalize("  Thêm Việc  "), "thêm việc")
    }

    func testFoldingDiacriticsStripsVietnameseAccents() {
        XCTAssertEqual(TextNormalizer.foldingDiacritics("thêm việc học bài"), "them viec hoc bai")
    }
}
