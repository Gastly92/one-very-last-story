@testable import OneVeryLastStory
import XCTest

/// Places as ChatGPT is asked about them,
/// with fake answers.
@MainActor
final class ChatGPTPlacesTests: XCTestCase {
  /// What the Keeper sends for a cellar.
  private static let cellar = """
    {"places": [{"name": " Cellar ", \
    "look": "Dark.", "exit": "A door", \
    "instead": " ", \
    "spots": [ \
    {"name": "Safe", "note": "Old.", \
    "layers": [ \
    {"name": "Lock", "size": 6}], \
    "items": [ \
    {"item": "deed", "count": 1, \
    "hidden": 9, "die": 0, \
    "sign": ""}, \
    {"item": "wire", "count": 1, \
    "hidden": 12, "die": 7, \
    "trap": true, \
    "sign": "a glint"}, \
    {"item": "dust", "count": 1}]}, \
    {"name": "safe"}, {"name": " "}], \
    "exits": [ \
    {"sign": "A vent", \
    "minutes": 99999}, \
    {"sign": "A hatch"}, \
    {"sign": ""}], \
    "people": [ \
    {"name": "Clerk"}]}, \
    {"name": "", "look": ""}]}
    """

  private let kit = PlaceKit()

  private func call(
    _ name: String,
    _ json: String
  ) -> ToolCall {
    ToolCall(
      name: name, arguments: Data(json.utf8)
    )
  }

  /// The Keeper's place is held to the app's
  /// bounds, with what it hides apart.
  func testLays() async throws {
    let transport = FakeTransport([
      .models,
      .answer([
        SSE.function("lay", Self.cellar),
      ]),
    ])
    let keeper = ChatGPTReviewer(
      access: FakeAccess(),
      transport: transport
    )
    let made = try await keeper.building(
      Site(
        save: try kit.save(), need: .here
      )
    )
    XCTAssertEqual(made.count, 1)
    XCTAssertEqual(made[0].sign, "A door")
    XCTAssertNil(made[0].instead)
    check(made[0].place)
  }

  private func check(_ place: Place) {
    XCTAssertEqual(place.name, "Cellar")
    XCTAssertEqual(
      place.exits,
      [
        Exit(
          sign: "A vent",
          minutes: Exit.longest
        ),
        Exit(sign: "A hatch"),
      ]
    )
    XCTAssertEqual(
      place.folk, [Newcomer(name: "Clerk")]
    )
    XCTAssertEqual(
      place.spots.map(\.name), ["Safe"]
    )
    let safe = place.spots[0]
    XCTAssertEqual(safe.note, "Old.")
    XCTAssertEqual(
      safe.layers, [Layer("Lock", 6)]
    )
    XCTAssertEqual(
      safe.items.map(\.item), ["dust"]
    )
    XCTAssertEqual(
      safe.secrets.map(\.die), [nil, 6]
    )
    XCTAssertEqual(
      safe.secrets.map(\.sign),
      [nil, "a glint"]
    )
  }

  /// What the Keeper is asked, for each
  /// need.
  func testWanted() throws {
    var save = try kit.save()
    save.world.lay(Place(
      name: "Den", look: "Snug."
    ))
    for (need, part) in [
      (.here, "all of it"),
      (
        .filling(PlaceKit.crypt),
        "Its spots: Coffin:  (layers Lid"
      ),
      (
        .beyond(PlaceKit.crypt.exits),
        "A damp stair (3 min)"
      ),
      (.toward("Bay"), "on the way to Bay"),
    ] as [(Site.Need, String)] {
      let asked = ChatGPT.wanted(
        Site(save: save, need: need)
      )
      XCTAssertTrue(asked.contains(part))
    }
    XCTAssertTrue(
      ChatGPT.wanted(
        Site(
          save: save, need: .toward("Bay")
        )
      )
      .contains("Unseen places: Den: Snug.")
    )
    XCTAssertNoThrow(
      try JSONSerialization.jsonObject(
        with: Data(ChatGPT.layTools.utf8)
      )
    )
  }

  /// An answer that isn't theirs, or doesn't
  /// fit, is refused; so are the narrator's
  /// with nothing named.
  func testRefused() {
    for (name, error) in [
      ("fly", ToolError.unknown("fly")),
      ("lay", .invalid("lay")),
    ] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.places(
          call(name, "{}")
        )
      ) {
        XCTAssertEqual(
          $0 as? ToolError, error
        )
      }
    }
    for (name, json) in [
      (
        "travel",
        #"{"action": "a", "to": " "}"#
      ),
      (
        "search",
        #"{"action": "a", "label": "L"}"#
      ),
    ] {
      XCTAssertThrowsError(
        try Tools.step(
          for: call(name, json), scene: 0
        )
      )
    }
  }

  /// The narrator's calls read as they're
  /// written.
  func testCalls() throws {
    let nook = Nook(
      name: "Bin", note: "empty"
    )
    for step in [
      kit.go("A damp stair"),
      kit.search("Shelf"),
      .stage(
        action: "a",
        effects: [.place(.spotted(nook))]
      ),
    ] {
      XCTAssertEqual(
        try Tools.step(
          for: Tools.call(for: step),
          scene: 0
        ),
        step
      )
    }
    let blank = call("change", """
      {"action": "a", "effects": \
      [{"kind": "spot", "who": "Bin"}]}
      """)
    XCTAssertEqual(
      try Tools.step(for: blank, scene: 0),
      .stage(
        action: "a",
        effects: [
          .place(
            .spotted(Nook(name: "Bin"))
          ),
        ]
      )
    )
    XCTAssertEqual(
      ToolEffect(.place(.lost("Moor"))).kind,
      "place"
    )
  }

  /// The check hears where they are and what
  /// the spots hold, says where they went,
  /// and never gives away what's hidden
  /// there.
  func testReview() throws {
    let save = try kit.save()
    var turn = ReviewRequest(
      message: "",
      layers: [],
      items: [],
      rolls: [],
      text: [],
      answers: []
    )
    turn.place = "Crypt"
    turn.spots = save.world.here?.spots ?? []
    let read = ChatGPT.reading(turn)
    XCTAssertTrue(
      read.contains("at the end: Crypt")
    )
    XCTAssertTrue(
      read.contains("Shelf: ring ×1")
    )
    let review = try ChatGPTReviewer.review(
      call("report", """
        {"effects": [], "evidence": "", \
        "place": "the ring room"}
        """)
    )
    XCTAssertTrue(turn.tells(review))
    XCTAssertEqual(
      turn.discreet(review),
      .changes([], evidence: "")
    )
  }
}
