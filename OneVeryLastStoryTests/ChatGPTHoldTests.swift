@testable import OneVeryLastStory
import XCTest

/// A live answer's tool call is its step
/// only once the answer succeeds.
@MainActor
final class ChatGPTHoldTests: XCTestCase {
  private let kit = TurnKit()

  /// Plays a turn whose answer is `lines`,
  /// expecting `expected`; nothing is
  /// rolled, paid or finished.
  private func refuse(
    _ lines: [String],
    as expected: some Error & Equatable,
    line: UInt = #line
  ) async {
    let game = kit.campaign()
    await kit.refuse(
      "Go",
      in: game,
      with: kit.chatGPT(
        FakeTransport(
          [.models, Reply(lines: lines)]
        )
      ),
      as: expected,
      die: FakeDie([3]),
      line: line
    )
    let save = game.save
    XCTAssertEqual(
      save?.log.count, 0, line: line
    )
    XCTAssertEqual(
      save?.pending?.rolls.count ?? 0,
      0,
      line: line
    )
    XCTAssertEqual(
      kit.arrows(game), 5, line: line
    )
  }

  /// A roll, then the answer fails.
  func testFailedAfterRoll() async {
    await refuse(
      [
        SSE.text("You loose"),
        SSE.call(kit.shot),
        SSE.line(
          ["type": "response.failed"]
        ),
      ],
      as: ChatGPTError.failed("0")
    )
  }

  /// A finish, then the answer stops.
  func testCutOffAfterFinish() async {
    await refuse(
      [SSE.call(.finish(kit.done))],
      as: ChatGPTError.cutOff
    )
  }

  /// Two calls in one answer.
  func testManyCalls() async {
    await refuse(
      [
        SSE.call(kit.shot),
        SSE.call(.finish(kit.done)),
        SSE.completed,
      ],
      as: ChatGPTError.manyCalls
    )
  }

  /// A call from another namespace isn't
  /// one of the app's tools.
  func testOtherNamespace() async {
    await refuse(
      [
        SSE.call(kit.shot, namespace: "web"),
        SSE.completed,
      ],
      as: ToolError.unknown("web.roll")
    )
  }
}
