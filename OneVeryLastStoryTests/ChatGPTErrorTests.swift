@testable import OneVeryLastStory
import XCTest

/// How the live narrator's answers fail.
@MainActor
final class ChatGPTErrorTests: XCTestCase {
  private let kit = TurnKit()

  /// Plays a turn the server answers with
  /// `replies`, expecting `expected`.
  private func refuse(
    _ replies: [Reply],
    as expected: ChatGPTError,
    line: UInt = #line
  ) async {
    await kit.refuse(
      "Go",
      in: kit.campaign(),
      with: kit.chatGPT(
        FakeTransport(replies)
      ),
      as: expected,
      line: line
    )
  }

  /// The model list fails, or lists none.
  func testNoModel() async {
    await refuse(
      [.failed(401)], as: .refused
    )
    let hidden = Reply(
      lines: [
        #"{"models": [{"slug": "x", "#
          + #""display_name": "X", "#
          + #""visibility": "hide"}]}"#,
      ]
    )
    await refuse([hidden], as: .noModel)
  }

  /// A refused answer, by its code or its
  /// status.
  func testRefused() async {
    let cases: [(Reply, ChatGPTError)] = [
      (
        .failed(
          429,
          code: "subscription_sharing_"
            + "usage_limit_exceeded"
        ),
        .usageLimit
      ),
      (.failed(403), .notAllowed),
      (.failed(500), .status(500)),
      (
        .failed(400, code: "bad_input"),
        .failed("bad_input", status: 400)
      ),
      // A code that names a limit, though
      // the app doesn't know it.
      (
        .failed(
          400, code: "plan_usage_limit_hit"
        ),
        .usageLimit
      ),
    ]
    for (reply, error) in cases {
      await refuse(
        [.models, reply], as: error
      )
    }
  }

  /// An answer that fails as it streams,
  /// or stops before it's complete.
  func testFailsMidAnswer() async {
    let failed = SSE.line(
      [
        "type": "response.failed",
        "response": [
          "error": ["code": "server_error"],
        ],
      ]
    )
    let cases: [(String, ChatGPTError)] = [
      (failed, .failed("server_error")),
      (
        SSE.line(
          ["type": "response.failed"]
        ),
        .status(0)
      ),
      (
        SSE.line(
          ["type": "response.incomplete"]
        ),
        .cutOff
      ),
      (
        SSE.line(
          [
            "type": "error",
            "code": "subscription_sharing_"
              + "usage_unavailable",
          ]
        ),
        .unavailable
      ),
    ]
    for (event, error) in cases {
      let answer = Reply(
        lines: [SSE.text("Half"), event]
      )
      await refuse(
        [.models, answer], as: error
      )
    }
    let unfinished = Reply(
      lines: [SSE.text("Half")]
    )
    await refuse(
      [.models, unfinished], as: .cutOff
    )
  }

  /// Every plan-use code, and the statuses
  /// that mean something by themselves.
  func testCodes() {
    let sharing = "subscription_sharing_"
    let scope = "chatpass_v2_"
    let codes: [String: ChatGPTError] = [
      "rate_limit_exceeded": .usageLimit,
      "insufficient_quota": .usageLimit,
      "usage_limit_reached": .usageLimit,
      "window_quota_spent": .usageLimit,
      sharing + "usage_limit_exceeded":
        .usageLimit,
      sharing + "usage_unavailable":
        .unavailable,
      sharing + "user_unavailable":
        .unavailable,
      sharing + "user_not_eligible":
        .notAllowed,
      sharing + "invalid_user": .refused,
      scope + "scope_not_authorized":
        .notAllowed,
      scope + "invalid_authorization_"
        + "context": .notAllowed,
    ]
    for (code, error) in codes {
      XCTAssertEqual(
        ChatGPTError(
          status: 400, code: code
        ),
        error
      )
    }
    let statuses: [Int: ChatGPTError] = [
      401: .refused,
      403: .notAllowed,
      429: .usageLimit,
      503: .unavailable,
      502: .status(502),
    ]
    for (status, error) in statuses {
      XCTAssertEqual(
        ChatGPTError(
          status: status, code: nil
        ),
        error
      )
    }
  }

  /// Lines that aren't the narrator's are
  /// skipped.
  func testSkippedLines() throws {
    var reader = EventReader()
    let lines = [
      "event: response.created",
      "data: [DONE]",
      SSE.line(["type": "response.created"]),
      SSE.item(["type": "message"]),
      SSE.item(["type": "function_call"]),
    ]
    for line in lines {
      XCTAssertNil(try reader.read(line))
    }
    XCTAssertEqual(
      try reader.read(
        SSE.line(
          [
            "type":
              "response.output_text.delta",
          ]
        )
      ),
      ""
    )
    let bare = SSE.item(
      [
        "type": "function_call",
        "name": "finish",
      ]
    )
    XCTAssertNil(try reader.read(bare))
    XCTAssertEqual(
      reader.call,
      ToolCall(
        name: "finish", arguments: Data()
      )
    )
    XCTAssertThrowsError(
      try reader.read(bare)
    ) { error in
      XCTAssertEqual(
        error as? ChatGPTError, .manyCalls
      )
    }
    XCTAssertFalse(reader.isDone)
  }
}
