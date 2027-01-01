@testable import OneVeryLastStory
import XCTest

/// The Keeper's quests and the narrator's
/// `quest` change, as ChatGPT gives them.
@MainActor
final class ChatGPTQuestsTests: XCTestCase {
  private let kit = QuestKit()

  private func call(
    _ name: String,
    _ json: String
  ) -> ToolCall {
    ToolCall(
      name: name, arguments: Data(json.utf8)
    )
  }

  private let plan = """
    {"quests": [{\
    "name": " The cave raid ", \
    "truth": "T", \
    "giver": "Old Tam", \
    "hook": "H", \
    "heard_at": "Crypt", \
    "place": "Cave", \
    "minutes": 9999999, \
    "starts_in": 60, "lasts": 30, \
    "tells": ["time"], \
    "sign": "S", "scene": "C", \
    "ending": "E"}, \
    {"name": "b", "truth": "T", \
    "lasts": 0, "sign": " "}, \
    {"name": " ", "truth": "T"}]}
    """

  /// Read whole, and held to the bounds.
  func testPlots() async throws {
    let save = try kit.place.save()
    let now = save.upkeep.clock
    let table = ChatGPTReviewer(
      access: FakeAccess(),
      transport: FakeTransport([
        .models,
        .answer([
          SSE.function("plot", plan),
        ]),
      ])
    )
    let made = try await table
      .plotting(save)
    var raid = Quest(
      name: "The cave raid", truth: "T"
    )
    raid.giver = "Old Tam"
    raid.hook = "H"
    raid.haunt = "Crypt"
    raid.site = Quest.Site(
      place: "Cave",
      minutes: Exit.longest,
      origin: "crypt"
    )
    raid.span = Quest.Span(
      from: now + 60,
      until: now + 90,
      isKnown: true
    )
    raid.sign = "S"
    raid.scene = "C"
    raid.ending = "E"
    XCTAssertEqual(
      made,
      [raid, Quest(name: "b", truth: "T")]
    )
  }

  /// Anything else can't be used.
  func testBadCalls() throws {
    let save = try kit.place.save()
    for (bad, error) in [
      (call("lay", "{}"), .unknown("lay")),
      (call("plot", "{}"), .invalid("plot")),
    ] as [(ToolCall, ToolError)] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.quests(
          bad, in: save
        )
      ) {
        XCTAssertEqual(
          $0 as? ToolError, error
        )
      }
    }
  }

  /// The Keeper sees what's going on, all of
  /// it, here and when it makes places.
  func testGround() throws {
    var save = try kit.save()
    var old = QuestKit.rumor("old")
    old.stage = .done
    save.plot.quests += [
      old, QuestKit.rumor("b"),
    ]
    let ground = ChatGPT.ground(save)
    let afoot = """
      Afoot: The cave raid: Smugglers want \
      the pearl. At: Cave. From day
      """
    XCTAssertTrue(ground.contains(afoot))
    XCTAssertTrue(
      ground.contains(
        "Quests that are over: old"
      )
    )
    XCTAssertTrue(
      ChatGPT.wanted(
        Site(save: save, need: .here)
      )
      .contains(afoot)
    )
    XCTAssertEqual(
      ChatGPT.afoot(try kit.place.save()),
      "Afoot: nothing"
    )
  }

  func testTools() throws {
    for tools in [
      ChatGPT.plotTools, "[\(ChatGPT.deed)]",
    ] {
      XCTAssertNoThrow(
        try JSONSerialization.jsonObject(
          with: Data(tools.utf8)
        )
      )
    }
  }

  /// Each deed comes back the same, and one
  /// that isn't whole is refused.
  func testDeeds() throws {
    let deeds: [Effect] = [
      .quest(.take("A")),
      .quest(.learn("A", "b")),
      .quest(.finish("A")),
      .quest(.drop("A")),
    ]
    XCTAssertEqual(
      try deeds.map(ToolEffect.init).read(),
      deeds
    )
    for json in [
      #"{"kind": "quest"}"#,
      """
      {"kind": "quest", "quest": \
      {"name": "A", "what": "learn"}}
      """,
    ] {
      let bad = try JSONDecoder().decode(
        ToolEffect.self,
        from: Data(json.utf8)
      )
      XCTAssertThrowsError(try [bad].read())
    }
  }

  /// How fast they go, and on foot when it
  /// isn't said.
  func testPace() throws {
    for pace in [1, 12] {
      let step = Step.travel(
        Trip(
          action: "a", goal: "b", pace: pace
        )
      )
      XCTAssertEqual(
        try Tools.step(
          for: Tools.call(for: step),
          scene: 0
        ),
        step
      )
    }
  }
}
