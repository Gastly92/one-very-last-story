@testable import OneVeryLastStory
import XCTest

/// The Joker between turns, as ChatGPT is
/// asked, with fake answers.
@MainActor
final class ChatGPTJokerTests: XCTestCase {
  private let kit = JokerKit()

  private func call(
    _ name: String,
    _ json: String
  ) -> ToolCall {
    ToolCall(
      name: name, arguments: Data(json.utf8)
    )
  }

  private func table(
    _ name: String,
    _ json: String
  ) -> ChatGPTReviewer {
    ChatGPTReviewer(
      access: FakeAccess(),
      transport: FakeTransport([
        .models,
        .answer([SSE.function(name, json)]),
      ])
    )
  }

  /// What it can do, held to the app's
  /// bounds.
  func testStirs() async throws {
    let joker = table("stir", """
      {"kind": "way", "notice": "A glow.", \
      "sign": " A light ", \
      "minutes": 99999, \
      "truth": "A camp.", \
      "price": "Wolves."}
      """)
    let prank = try await joker.stirring(
      Antic(save: try kit.save())
    )
    XCTAssertEqual(
      prank,
      Prank(
        act: .way(
          Exit(
            sign: "A light",
            minutes: Exit.longest,
            truth: """
              A camp. The catch: Wolves.
              """
          )
        ),
        notice: "A glow."
      )
    )
  }

  /// Each kind, with the least it needs.
  func testKinds() {
    XCTAssertEqual(
      try ChatGPTReviewer.prank(
        call("stir", """
          {"kind": "thing", "place": "a", \
          "spot": "b", "item": "c", \
          "price": "d"}
          """)
      )?.act,
      .thing(plain)
    )
    XCTAssertNil(
      try ChatGPTReviewer.prank(
        call("stir", #"{"kind": "nothing"}"#)
      )
    )
  }

  private let hatch = """
    "kind": "way", "sign": "A hatch", \
    "truth": "T.", "price": "P."
    """
  private let hidden = """
    "kind": "thing", "place": "Crypt", \
    "spot": "Shelf", "item": "cure", \
    "count": 99, "hidden": 1, \
    "price": "It burns.", "sign": " "
    """

  private var cure: Plant {
    var stack = Stack(
      item: "cure", count: 20
    )
    stack.note = "It burns."
    return Plant(
      place: "Crypt",
      spot: "Shelf",
      secret: Secret(
        stack: stack, target: 5
      )
    )
  }

  /// Every kind reads as it's written.
  func testActs() {
    let exit = Exit(
      sign: "A hatch",
      truth: "T. The catch: P."
    )
    for (json, act) in [
      (#""kind": "event""#, .event),
      (
        #""kind": "idea", "who": "Guard""#,
        .idea("Guard")
      ),
      (hatch, .way(exit)),
      (hidden, .thing(cure)),
    ] as [(String, Prank.Act)] {
      XCTAssertEqual(
        try ChatGPTReviewer.prank(
          call("stir", "{\(json)}")
        ),
        Prank(act: act)
      )
    }
  }

  /// A thing with nothing else said of it.
  private var plain: Plant {
    var stack = Stack(item: "c", count: 1)
    stack.note = "d"
    return Plant(
      place: "a",
      spot: "b",
      secret: Secret(
        stack: stack, target: 10
      )
    )
  }

  /// Help with no price, or anything else
  /// that doesn't fit, is refused.
  func testRefused() {
    for json in [
      "{}",
      #"{"kind": "fly"}"#,
      #"{"kind": "idea", "who": " "}"#,
      """
      {"kind": "way", "sign": "A light", \
      "truth": "A camp."}
      """,
      """
      {"kind": "thing", "place": "a", \
      "spot": "b", "item": "c"}
      """,
    ] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.prank(
          call("stir", json)
        )
      )
    }
    XCTAssertThrowsError(
      try ChatGPTReviewer.prank(
        call("fly", "{}")
      )
    )
    for name in ["fly", "plead"] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.plea(
          call(name, #"{"ask": " "}"#)
        )
      )
    }
    for name in ["fly", "jest"] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.jest(
          call(name, "[]")
        )
      )
    }
  }

  /// What the Joker sees: what's hidden, and
  /// where no one has looked.
  func testScene() throws {
    var save = try kit.save()
    save.world.lay(PlaceKit.cave)
    save.world.places[0].spots[0]
      .searched = 1
    let scene = ChatGPT.scene(
      Antic(save: save, plea: "Warmth.")
    )
    for part in [
      "Hidden: Coffin: ring ×1",
      "place Crypt, spot Shelf",
      "place Cave (not seen yet), spot Pool",
      "The Guardian asks: Warmth.",
    ] {
      XCTAssertTrue(
        scene.contains(part), part
      )
    }
    XCTAssertFalse(
      scene.contains("spot Coffin")
    )
    XCTAssertTrue(
      ChatGPT.scene(Antic(save: save))
        .contains("asks: nothing")
    )
    for json in [
      ChatGPT.stirTools, ChatGPT.pleadTools,
      ChatGPT.jestTools,
    ] {
      XCTAssertNoThrow(
        try JSONSerialization.jsonObject(
          with: Data(json.utf8)
        )
      )
    }
  }

  /// The narrator plays an idea as their
  /// own.
  func testIdea() {
    XCTAssertTrue(
      ChatGPT.stirring(
        Stir(who: "Guard", what: "Run!")
      )
      .contains("Guard has got something")
    )
    XCTAssertEqual(
      ChatGPT.stirring(nil), ""
    )
  }
}
