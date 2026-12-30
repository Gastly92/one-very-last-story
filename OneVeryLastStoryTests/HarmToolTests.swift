@testable import OneVeryLastStory
import XCTest

/// Harm in the tools and prompts.
@MainActor
final class HarmToolTests: XCTestCase {
  private let harm = HarmKit()

  /// A blow and lasting harm go through the
  /// tools as they were.
  func testRoundTrips() throws {
    var deadly = Blow(
      what: "the drop", die: nil
    )
    deadly.play = -3
    let steps: [Step] = [
      .finish(harm.ending("", deadly)),
      .finish(harm.ending("", harm.arrow)),
      .stage(
        action: "a",
        effects: [
          .afflict(harm.chill),
          .relieve("Chill"),
        ]
      ),
    ]
    for step in steps {
      let back = try Tools.step(
        for: Tools.call(for: step), scene: 0
      )
      guard case .finish(let ending) = back
      else {
        XCTAssertEqual(back, step)
        continue
      }
      XCTAssertEqual(
        .finish(
          Ending(
            text: [""],
            suggestions: ending.suggestions,
            scene: 0,
            gist: ending.gist,
            met: ending.met,
            blow: ending.blow
          )
        ),
        step
      )
    }
  }

  /// What a model fills an unused blow with
  /// is none; one that says something needs
  /// a die.
  func testBlows() throws {
    func finish(
      _ blow: String
    ) throws -> Blow? {
      let step = try Tools.step(
        for: ToolCall(
          name: "finish",
          arguments: Data(
            """
            {"suggestions":[],"play":9,\
            "blows":[\(blow)]}
            """.utf8
          )
        ),
        scene: 0
      )
      guard case .finish(let ending) = step
      else { return nil }
      return ending.blow
    }
    XCTAssertNil(
      try finish(#"{"what":" ","die":0}"#)
    )
    let hit = try finish(
      #"{"what":"a fist","die":5}"#
    )
    XCTAssertEqual(hit?.die, 4)
    XCTAssertEqual(hit?.play, 5)
    XCTAssertThrowsError(
      try finish(#"{"what":"x","die":0}"#)
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .invalid("blows")
      )
    }
  }

  /// Lasting harm needs a name, a die and a
  /// time.
  func testUnusableConditions() {
    for json in [
      #"{"kind":"afflict"}"#,
      """
      {"kind":"afflict","condition":\
      {"name":"Chill","die":4}}
      """,
      """
      {"kind":"afflict","condition":\
      {"name":"Chill","every":4}}
      """,
      #"{"kind":"relieve"}"#,
    ] {
      XCTAssertThrowsError(
        try JSONDecoder().decode(
          ToolEffect.self,
          from: Data(json.utf8)
        )
        .effect()
      )
    }
  }

  /// Harm the review reads is left out: the
  /// dice settle it.
  func testReviewLeavesHarm() throws {
    let review = try ChatGPTReviewer.review(
      ToolCall(
        name: "report",
        arguments: Data("""
          {"effects":[{"kind":"hurt",\
          "amount":3},{"kind":"heal",\
          "amount":1}],"evidence":"Ow.",\
          "minutes":12}
          """.utf8)
      )
    )
    XCTAssertEqual(
      review,
      .changes(
        [.heal(1)],
        evidence: "Ow.",
        minutes: 12
      )
    )
  }

  /// The prompts carry lasting harm.
  func testPrompts() {
    var save = harm.save
    save.conditions = [harm.chill]
    XCTAssertTrue(
      ChatGPT.sheet(save).contains("""
        Lasting harm: Chill (d4 every 10 \
        minutes, until: a fire)
        """)
    )
  }

  /// What the narrator is asked after each
  /// ruling, with only `finish` to call.
  func testAftermath() throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    let drop = Hit(what: "the drop")
    for final in [true, false] {
      pending.toll = Toll(
        outcome: .agreed,
        hits: [drop],
        fate: Fate(
          isFinal: final, reason: "Why?"
        )
      )
      let context = TurnContext(
        save: harm.save,
        pending: pending,
        staged: harm.save,
        telling: Telling(),
        last: true
      )
      let asked = ChatGPT.asked(context)
      XCTAssertTrue(
        asked.contains("The drop: deadly")
      )
      XCTAssertTrue(asked.contains("Why?"))
      XCTAssertEqual(
        asked.contains("they die"), final
      )
      XCTAssertEqual(
        try ChatGPT.offered(context).count, 1
      )
    }
  }
}
