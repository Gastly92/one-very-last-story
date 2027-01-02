@testable import OneVeryLastStory
import XCTest

/// What's shot or thrown comes down whole or
/// breaks, where it can be picked up again.
@MainActor
final class LandingTests: XCTestCase {
  private let kit = PlaceKit()

  /// A throw of `cost` at the guard.
  private func toss(
    _ cost: [Effect],
    _ landing: Landing?,
    by others: [String] = []
  ) -> Step {
    .roll(
      Request(
        action: "toss",
        target: 10,
        tries: ([nil] + others).map {
          Request.Try(who: $0, label: "Toss")
        },
        cost: cost,
        landing: landing
      )
    )
  }

  private func darts(
    _ count: Int = 1
  ) -> [Effect] {
    [.use(item: "dart", count: count)]
  }

  private func dart(
    _ target: String? = "Guard",
    _ past: String? = "Shelf",
    sturdy: Bool = false
  ) -> Landing {
    Landing(
      item: "Dart",
      target: target,
      past: past,
      isSturdy: sturdy
    )
  }

  private func ready() throws -> Save {
    try kit.save().applying([
      .add(item: "dart", count: 30),
      .ally(
        "Bram", .add(item: "dart", count: 2)
      ),
    ])
  }

  private func darts(
    of one: Companion?
  ) -> Int {
    one?.items.first { $0.item == "dart" }?
      .count ?? 0
  }

  /// A miss ends up in its spot, known to be
  /// the character's; a hit, on whoever it
  /// hit.
  func testWhole() async throws {
    let missed = try await kit.play(
      [toss(darts(), dart())],
      on: try ready(),
      PlaceTable(),
      [3],
      harm: [2]
    )
    XCTAssertEqual(
      missed.count(of: "dart"), 29
    )
    XCTAssertEqual(
      missed.shelves.map(\.spot), ["Shelf"]
    )
    XCTAssertNil(
      missed.log[0].rolls[0].broke
    )
    XCTAssertEqual(
      missed.log[0].effects.map(\.receipt),
      ["dart −1", "dart +1 (Shelf)"]
    )
    let hit = try await kit.play(
      [toss(darts(), dart())],
      on: try ready(),
      PlaceTable(),
      [15],
      harm: [2]
    )
    XCTAssertEqual(hit.shelves, [])
    XCTAssertEqual(
      darts(of: hit.person("Guard")), 1
    )
  }

  /// What breaks is gone, and both the
  /// player and the narrator are told.
  func testBroken() async throws {
    let save = try await kit.play(
      [toss(darts(3), dart())],
      on: try ready(),
      PlaceTable(),
      [3],
      harm: [1, 6, 1]
    )
    XCTAssertEqual(
      save.shelves.map(\.stack.count), [1]
    )
    let roll = save.log[0].rolls[0]
    XCTAssertEqual(
      roll.broke,
      Stack(item: "dart", count: 2)
    )
    XCTAssertEqual(
      roll.report,
      "Toss: rolled 3, needed 10: failure. "
        + "Broken: dart ×2"
    )
    XCTAssertEqual(
      roll.card.detail,
      "Rolled 3, needed 10\n"
        + "Broken: dart ×2"
    )
  }

  /// Each one's own roll says how theirs
  /// came down, with what broke of all of
  /// them told once.
  func testEach() async throws {
    let save = try await kit.play(
      [
        toss(
          darts() + [
            .ally(
              "Bram",
              .use(item: "dart", count: 2)
            ),
          ],
          dart(),
          by: ["bram"]
        ),
      ],
      on: try ready(),
      PlaceTable(),
      [3, 15],
      harm: [1, 1, 2]
    )
    XCTAssertEqual(save.shelves, [])
    XCTAssertEqual(
      darts(of: save.person("Guard")), 1
    )
    XCTAssertEqual(
      save.log[0].rolls.map(\.broke?.count),
      [2, nil]
    )
  }

  /// A sturdy thing never breaks. One with
  /// nowhere named to go, or a name no one
  /// here has, falls in the place itself;
  /// only the thing named comes down.
  func testSturdy() async throws {
    for landing in [
      dart(nil, nil, sturdy: true),
      dart(
        "Ghost", "the moon", sturdy: true
      ),
    ] {
      let save = try await kit.play(
        [
          toss(
            darts() + [
              .use(item: "gold", count: 1),
              .add(item: "ash", count: 1),
            ],
            landing
          ),
        ],
        on: try ready(),
        PlaceTable(),
        [15]
      )
      XCTAssertEqual(
        save.shelves.map(\.id),
        ["Crypt/Crypt/dart"]
      )
    }
  }

  /// A place that isn't made is made first;
  /// if it can't be, the thing lies where
  /// they are.
  func testNowhere() async throws {
    var start = try ready()
    start.world = World()
    let tables = [
      PlaceTable([
        [Made(place: PlaceKit.crypt)],
      ]),
      PlaceTable(),
    ]
    for (table, spots) in zip(
      tables, [["Shelf"], ["Here"]]
    ) {
      let save = try await kit.play(
        [
          toss(
            darts(),
            dart(nil, sturdy: true)
          ),
        ],
        on: start,
        table,
        [3]
      )
      XCTAssertEqual(
        save.shelves.map(\.spot), spots
      )
      XCTAssertEqual(
        save.log[0].rolls.count, 1
      )
    }
    let bare = Request(
      action: "toss",
      label: "Toss",
      target: 1
    )
    XCTAssertEqual(
      bare.leaving(on: start), []
    )
  }

  /// A call that shoots comes back the same;
  /// one that names nothing shoots nothing.
  func testCalls() throws {
    for landing in [
      nil,
      dart(),
      dart(nil, nil, sturdy: true),
    ] {
      let asked = toss(darts(), landing)
      XCTAssertEqual(
        try Tools.step(
          for: Tools.call(for: asked),
          scene: 0
        ),
        asked
      )
    }
    let blank = """
      {"action": "toss", "target": 10,
      "tries": [{"label": "Toss"}],
      "shot": {"item": " ", "past": ""}}
      """
    XCTAssertEqual(
      try Tools.step(
        for: ToolCall(
          name: "roll",
          arguments: Data(blank.utf8)
        ),
        scene: 0
      ),
      toss([], nil)
    )
  }
}
