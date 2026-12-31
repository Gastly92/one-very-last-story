@testable import OneVeryLastStory
import XCTest

/// Other people in the narrator's tools and
/// prompts.
@MainActor
final class PeopleToolTests: XCTestCase {
  private let fight = FightKit()

  private func effect(
    _ json: String
  ) throws -> Effect {
    try JSONDecoder().decode(
      ToolEffect.self, from: Data(json.utf8)
    )
    .effect()
  }

  /// The blows `finish` gives, whoever
  /// they're for.
  private func finish(
    _ blows: String
  ) throws -> Ending? {
    let step = try Tools.step(
      for: ToolCall(
        name: "finish",
        arguments: Data(
          """
          {"suggestions": [], "play": 2, \
          "blows": [\(blows)]}
          """.utf8
        )
      ),
      scene: 0
    )
    guard case .finish(let ending) = step
    else { return nil }
    return ending
  }

  /// Someone coming in, and changes to their
  /// layers, go through the tools as they
  /// were.
  func testRoundTrips() throws {
    let effects: [Effect] = [
      .enter(
        Newcomer(
          name: "Hounds",
          count: 3,
          note: "wet"
        )
      ),
      .ally("Bram", .heal(2)),
      .ally(
        "Bram",
        .layer(
          .gain(layer: "Coat", amount: 1)
        )
      ),
      .ally(
        "Bram", .layer(.lose(layer: "Coat"))
      ),
    ]
    let step = Step.stage(
      action: "a", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    XCTAssertEqual(
      ToolEffect(.sheet(fight.bram)).kind,
      "sheet"
    )
    XCTAssertThrowsError(
      try effect(#"{"kind":"enter"}"#)
    )
    XCTAssertEqual(
      try effect(
        #"{"kind":"enter","who":"Boy"}"#
      ),
      .enter(Newcomer(name: "Boy"))
    )
  }

  /// Harm to someone else is a blow too, not
  /// a change.
  func testNoHarm() {
    XCTAssertThrowsError(
      try effect("""
        {"kind":"hurt","amount":2,\
        "who":"Bram"}
        """)
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .invalid("hurt")
      )
    }
  }

  /// The character's blow and the others',
  /// told apart by `who`; a deadly one keeps
  /// its die to spare.
  func testBlows() throws {
    let ending = try XCTUnwrap(
      try finish("""
        {"who": "The Character", \
        "what": "a bolt", "die": 6}, \
        {"who": " Guard ", \
        "what": "your knife", "die": 4, \
        "deadly": "yes"}, \
        {"who": "", "what": "", "die": 0}
        """)
    )
    XCTAssertEqual(
      ending.blow,
      Blow(what: "a bolt", die: 6, play: 2)
    )
    let strike = Blow(
      what: "your knife",
      die: nil,
      play: 2,
      who: "Guard",
      spare: 4
    )
    XCTAssertEqual(ending.strikes, [strike])
    let again = try Tools.step(
      for: Tools.call(for: .finish(ending)),
      scene: 0
    )
    XCTAssertEqual(again, .finish(ending))
    XCTAssertEqual(
      ChatGPT.blows(ending),
      "a bolt; your knife for Guard"
    )
    XCTAssertEqual(
      ChatGPT.blows(nil), "none"
    )
    XCTAssertNil(try finish("")?.strikes)
  }

  /// The narrator sees everyone here, with
  /// how many stand, who they are and their
  /// layers, and only the names of those who
  /// left.
  func testSheet() throws {
    var save = fight.save
    save.others[0].count = 4
    save.others[0].note = "tired"
    save.others[0].layers[0].now = 0
    save = try save.applying(
      [
        .teach(
          "Guard",
          .learn(
            Trait(
              name: "Watchful",
              kind: .skill,
              note: "Alert",
              bonus: 3
            )
          )
        ),
        .enter(Newcomer(name: "Boy")),
      ]
    )
    save.others.append(
      FightKit.sheet(
        "Wolf", [Layer("Hide", 2)]
      )
    )
    save = try save.applying(
      [.leave("Wolf")]
    )
    let sheet = ChatGPT.sheet(save)
    for part in [
      "Companions: Bram:  (layers Coat 2",
      "Others here: Guard (3 of 4 standing; "
        + "tired):  (layers Helm 0 of 3, "
        + "Orders 5 of 5); Boy: ",
      "not here now: Wolf",
      "Others' skills: Guard, Watchful",
    ] {
      XCTAssertTrue(
        sheet.contains(part), part
      )
    }
  }
}
