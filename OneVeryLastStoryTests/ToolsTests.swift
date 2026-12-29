@testable import OneVeryLastStory
import XCTest

/// The narrator model's tools, as calls.
final class ToolsTests: XCTestCase {
  private let kit = TurnKit()

  /// A call for `name` with `json`.
  private func call(
    _ name: String,
    _ json: String
  ) -> ToolCall {
    ToolCall(
      name: name,
      arguments: Data(json.utf8)
    )
  }

  /// Every step comes back the same from
  /// the call that asks for it.
  func testCallsRoundTrip() throws {
    let effects: [Effect] = [
      .gainGold(2),
      .spendGold(1),
      .add(item: "rope", count: 1),
      .use(item: "arrow", count: 2),
      .hurt(3),
      .heal(1),
    ]
    let steps: [Step] = [
      kit.shot,
      .stage(
        action: "loot", effects: effects
      ),
      .finish(
        Ending(
          text: [],
          suggestions: ["Run"],
          scene: 2
        )
      ),
    ]
    for step in steps {
      XCTAssertEqual(
        try Tools.step(
          for: Tools.call(for: step),
          scene: 0
        ),
        step
      )
    }
  }

  /// What a call may leave out: a roll's
  /// view of the play, its cost and whose
  /// it is, and a finish's scene (it stays).
  func testLeftOut() throws {
    let roll = call("roll", """
      {"action":"a","target":5,\
      "tries":[{"label":"A"}]}
      """)
    XCTAssertEqual(
      try Tools.step(for: roll, scene: 0),
      .roll(
        Request(
          action: "a", label: "A", target: 5
        )
      )
    )
    let finish = call(
      "finish", #"{"suggestions":[]}"#
    )
    XCTAssertEqual(
      try Tools.step(for: finish, scene: 1),
      .finish(
        Ending(
          text: [], suggestions: [], scene: 1
        )
      )
    )
  }

  /// A change with an item it doesn't
  /// take is refused.
  func testExtraItemRefused() {
    let hurt = call("change", """
      {"action":"a","effects":[{"kind":\
      "hurt","amount":1,"item":"x"}]}
      """)
    XCTAssertThrowsError(
      try Tools.step(for: hurt, scene: 0)
    ) {
      XCTAssertEqual(
        $0 as? ToolError,
        .invalid("hurt")
      )
    }
  }
}
