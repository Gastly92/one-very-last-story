@testable import OneVeryLastStory
import XCTest

/// Someone's try at a jump, leaning on
/// `strength`.
func jump(
  _ who: String? = nil,
  _ strength: String? = nil
) -> Request.Try {
  Request.Try(
    who: who,
    label: "Jump",
    strength: strength
  )
}

/// A roll for all of `tries`.
func leap(
  _ tries: [Request.Try],
  action: String = "leap",
  play: Int = 0
) -> Step {
  .roll(
    Request(
      action: action,
      target: 12,
      tries: tries,
      play: play
    )
  )
}

/// The calls that ask for a roll.
final class RollCallTests: XCTestCase {
  private func step(
    _ tries: String,
    play: Int = 0
  ) throws -> Step {
    let json = """
      {"action": "leap", "target": 12,
      "play": \(play), "tries": [\(tries)]}
      """
    return try Tools.step(
      for: ToolCall(
        name: "roll",
        arguments: Data(json.utf8)
      ),
      scene: 0
    )
  }

  /// A roll for several comes back the
  /// same from the call that asks for it.
  /// Blank names are none, and a view past
  /// the scale is held to it.
  func testCalls() throws {
    let asked = leap(
      [jump(nil, "Jumping"), jump("Mira")],
      play: 5
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: asked),
        scene: 0
      ),
      asked
    )
    XCTAssertEqual(
      try step(
        """
        {"who": " ", "label": "Jump",
        "strength": "Jumping"},
        {"who": "Mira ", "label": "Jump",
        "strength": ""}
        """,
        play: 40
      ),
      asked
    )
  }

  /// Refused: no one trying, one person
  /// twice, and more than a full party.
  func testRefusedCalls() {
    let crowd = (0...Request.most).map {
      #"{"who": "g\#($0)", "label": "x"}"#
    }
    let calls = [
      "",
      """
      {"who": "Mira", "label": "Jump"},
      {"who": "mira", "label": "Climb"}
      """,
      """
      {"label": "Jump"}, {"label": "Climb"}
      """,
      crowd.joined(separator: ", "),
    ]
    for call in calls {
      XCTAssertThrowsError(
        try step(call)
      ) {
        XCTAssertEqual(
          $0 as? ToolError, .invalid("roll")
        )
      }
    }
  }
}
