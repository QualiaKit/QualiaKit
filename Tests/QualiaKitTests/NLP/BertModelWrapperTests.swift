import XCTest
import QualiaBert

final class BertModelWrapperTests: XCTestCase {
    func testInvalidModelURL() {
        let invalidURL = URL(fileURLWithPath: "/nonexistent/model.mlmodel")
        XCTAssertThrowsError(try BertModelWrapper(modelURL: invalidURL))
    }
}
