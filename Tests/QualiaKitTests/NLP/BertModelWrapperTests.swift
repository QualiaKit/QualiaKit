import XCTest
import QualiaBert

final class BertModelWrapperTests: XCTestCase {
    func testInvalidModelURL() {
        let invalidURL = URL(fileURLWithPath: "/nonexistent/model.mlmodel")
        XCTAssertThrowsError(try BertModelWrapper(modelURL: invalidURL))
    }
}

// CoreMLRuntimeTests covers the public fixtures. The protected production
// comparison runs separately through Tools/ModelContract.
