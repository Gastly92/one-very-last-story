@testable import OneVeryLastStory
import XCTest

/// An error of another kind, describing
/// itself with a name from the story.
private struct Named: Error,
  CustomStringConvertible {
  let description: String
}

final class DiagnosisTests: XCTestCase {
  private let hero = "Bram"

  private func check(
    _ codes: [(any Error, String)]
  ) {
    for (error, code) in codes {
      XCTAssertEqual(
        TurnProblem(error).detail, code
      )
    }
  }

  /// A failure's code tells its kind
  /// apart without what it carries: a
  /// name from the story never shows.
  func testOwnErrors() {
    check([
      (
        LedgerError.notPositive,
        "LedgerError.notPositive"
      ),
      (
        LedgerError.missing(hero),
        "LedgerError.missing"
      ),
      (
        LedgerError.tooMany(hero),
        "LedgerError.tooMany"
      ),
      (
        ToolError.unknown(hero),
        "ToolError.unknown"
      ),
      (
        ToolError.invalid(hero),
        "ToolError.invalid"
      ),
      (TurnError.stale, "TurnError.stale"),
      (
        ReviewError.noCall,
        "ReviewError.noCall"
      ),
    ])
  }

  /// A provider's code shows only if it's
  /// a status number or a listed code;
  /// errors of other kinds show nothing
  /// of themselves.
  func testOtherErrors() {
    let listed = "server_error"
    let unread = DecodingError.valueNotFound(
      String.self,
      .init(
        codingPath: [],
        debugDescription: hero
      )
    )
    check([
      (
        ChatGPTError.cutOff,
        "ChatGPTError.cutOff"
      ),
      (
        ChatGPTError.failed("404"),
        "ChatGPTError.failed.404"
      ),
      (
        ChatGPTError.failed(listed),
        "ChatGPTError.failed.server_error"
      ),
      (
        ChatGPTError.failed(hero),
        "ChatGPTError.failed"
      ),
      (
        URLError(.networkConnectionLost),
        "URLError.-1005"
      ),
      (unread, "DecodingError"),
      (
        Named(description: hero),
        Diagnosis.unknown
      ),
    ])
  }
}
