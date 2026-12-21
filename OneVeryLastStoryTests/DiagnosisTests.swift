@testable import OneVeryLastStory
import XCTest

final class DiagnosisTests: XCTestCase {
  /// A failure's code tells its kind
  /// apart without what it carries: a
  /// name from the story never shows.
  func testDiagnosis() {
    let name = "Bram the Bold"
    let codes: [(any Error, String)] = [
      (
        LedgerError.missing(name),
        "LedgerError.missing"
      ),
      (
        LedgerError.tooMany(name),
        "LedgerError.tooMany"
      ),
      (
        ToolError.invalid(name),
        "ToolError.invalid"
      ),
      (
        ChatGPTError.failed(
          "no_tool \(name)"
        ),
        "ChatGPTError.failed.no_tool"
      ),
      (
        URLError(.networkConnectionLost),
        "URLError.-1005"
      ),
    ]
    for (error, code) in codes {
      XCTAssertEqual(
        TurnProblem(error).detail, code
      )
    }
  }
}
