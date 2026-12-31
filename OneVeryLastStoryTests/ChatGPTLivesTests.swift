@testable import OneVeryLastStory
import XCTest

/// Death and after in the prompts and the
/// tools.
@MainActor
final class ChatGPTLivesTests: XCTestCase {
  private let kit = LivesKit()

  private func context(
    _ save: Save,
    _ message: String
  ) -> TurnContext {
    TurnContext(
      save: save,
      pending: Pending(
        id: "a", start: 0, message: message
      ),
      staged: save,
      telling: Telling()
    )
  }

  private func check(
    _ text: String,
    has parts: [String]
  ) {
    for part in parts {
      XCTAssertTrue(
        text.contains(part), part
      )
    }
  }

  /// The narrator is told whom the player
  /// goes on as, and the way back's terms.
  func testNarratorIsTold() throws {
    var save = kit.mourning(kit.way)
    let message = try XCTUnwrap(
      try save.take(.seek("Bram"))
    )
    save.upkeep.clock += 100
    let asked = ChatGPT.prompt(
      context(save, message)
    )
    check(
      asked,
      has: [
        "The character is Bram now.",
        "Mara died: A cut. What others "
          + "were to them: bram: friend.",
        "Pay the ferryman. (someone who",
        "it takes: moonflower ×2; within",
        "it leaves: Cold hands)",
        "Minutes left: 500.",
        "\"You\" is Bram from here on.",
      ]
    )
    let later = ChatGPT.prompt(
      context(save, "Go")
    )
    XCTAssertFalse(
      later.contains("from here on")
    )
  }

  /// One who walks it themselves is dead
  /// until then; nothing is said of anyone
  /// who's back.
  func testWalker() throws {
    var save = kit.mourning(kit.path)
    _ = try save.take(.walk)
    check(
      ChatGPT.passing(
        save.lives, at: save.upkeep.clock
      ),
      has: [
        "they walk it themselves",
        "it takes: nothing",
        "Until then the character is dead",
      ]
    )
    save.lives.fallen[0].stage = .back
    XCTAssertEqual(
      ChatGPT.passing(save.lives, at: 0),
      "\nThe character is Mara now."
    )
    XCTAssertEqual(
      ChatGPT.passing(Lives(), at: 0), ""
    )
  }

  /// What the narrator tells once the judge
  /// ruled.
  func testAftermath() {
    let toll = Toll(outcome: .agreed)
    var fate = Fate(
      isDead: true, reason: "Why?"
    )
    XCTAssertFalse(
      ChatGPT.aftermath(toll, fate)
        .contains("beyond reach")
    )
    fate.way = kit.way
    check(
      ChatGPT.aftermath(toll, fate),
      has: [
        "they die, but not beyond reach: "
          + "Pay the ferryman.",
        "their name as `fallen`",
      ]
    )
  }

  private func reviewer(
    _ name: String,
    _ json: String
  ) -> (ChatGPTReviewer, FakeTransport) {
    let transport = FakeTransport([
      .models,
      .answer([SSE.function(name, json)]),
    ])
    let made = ChatGPTReviewer(
      access: FakeAccess(),
      transport: transport
    )
    return (made, transport)
  }

  /// The judge allows the way back the
  /// Keeper named, by its own terms, and
  /// can't make one up.
  func testJudge() async throws {
    let ruled = """
      {"reason": "Not yet.", \
      "fate": "reachable"}
      """
    let (judge, transport) = reviewer(
      "sentence", ruled
    )
    let fate = try await judge.sentence(
      Trial(
        save: kit.save,
        message: "On",
        text: [],
        hits: [],
        plea: "",
        way: kit.way
      )
    )
    XCTAssertEqual(
      fate,
      Fate(
        isDead: true,
        reason: "Not yet.",
        way: kit.way
      )
    )
    let sent = await transport.replies
      .requests.last
    check(
      try XCTUnwrap(sent).prompt(),
      has: [
        "The way back the Keeper names: "
          + "Pay the ferryman.",
      ]
    )
    XCTAssertThrowsError(
      try ChatGPTReviewer.fate(
        ToolCall(
          name: "sentence",
          arguments: Data(ruled.utf8)
        )
      )
    )
  }

  private func read(
    _ way: String
  ) async throws -> (Way?, String) {
    let (keeper, transport) = reviewer(
      "report",
      """
      {"effects": [{"kind": "revive", \
      "who": "Mara"}], "evidence": "", \
      "minutes": 5, "way": \(way)}
      """
    )
    let review = try await keeper.review(
      ReviewRequest(
        message: "On",
        layers: [],
        items: [],
        rolls: [],
        text: [],
        answers: [],
        isGrave: true
      )
    )
    guard case let .changes(
      effects, _, _, asides
    ) = review else {
      return (nil, "")
    }
    XCTAssertEqual(
      effects, [.soul(.back("Mara"))]
    )
    let sent = await transport.replies
      .requests.last
    return (
      asides.way,
      try XCTUnwrap(sent).prompt()
    )
  }

  /// The Keeper names one in its report,
  /// held to the app's bounds; a blank one
  /// is none.
  func testKeeper() async throws {
    let (way, asked) = try await read("""
      {"how": " Pay. ", "takes": \
      [{"item": "coin"}, {"item": " "}, \
      {"item": "rope", "count": 500}], \
      "minutes": 1, "who": "fallen", \
      "leaves": "a chill", \
      "weakens": "Nerve"}
      """)
    let found = try XCTUnwrap(way)
    XCTAssertEqual(found.how, "Pay.")
    XCTAssertEqual(found.minutes, 60)
    XCTAssertTrue(found.isWalked)
    XCTAssertEqual(
      found.things.map(\.count), [1, 99]
    )
    check(
      asked,
      has: [
        "Could this turn kill the "
          + "character: yes",
      ]
    )
    let (none, _) = try await read("{}")
    XCTAssertNil(none)
  }

  /// `revive` and the name of the dead go
  /// through the tools as they were; the
  /// app's own word on time isn't a tool's.
  func testRoundTrips() throws {
    let effect = Effect.soul(.back("Mara"))
    let step = Step.stage(
      action: "rite", effects: [effect]
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    var ending = Ending(
      text: [], suggestions: [], scene: 0
    )
    ending.fallen = "Mara"
    let end = try Tools.step(
      for: Tools.call(for: .finish(ending)),
      scene: 0
    )
    XCTAssertEqual(end, .finish(ending))
    XCTAssertThrowsError(
      try ToolEffect(.soul(.lost("Mara")))
        .effect()
    )
    XCTAssertFalse(effect.wounds)
    XCTAssertEqual(
      Effect.soul(.lost("Mara")).receipt,
      "Time ran out for Mara"
    )
  }
}
