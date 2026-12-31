@testable import OneVeryLastStory
import XCTest

/// Going from place to place.
@MainActor
final class TravelTests: XCTestCase {
  private let kit = PlaceKit()
  private let door = Door(
    origin: "Crypt", sign: "A damp stair"
  )

  private func laid(
    _ save: Save
  ) throws -> Save {
    try save.applying([
      .place(
        .laid(PlaceKit.cave, behind: door)
      ),
    ])
  }

  /// A place that's made already is there at
  /// once, with who's in it. Those with the
  /// character come along, the rest stay,
  /// and are there on the way back.
  func testThereAndBack() async throws {
    let table = PlaceTable()
    let there = try await kit.play(
      [kit.go("a damp stair")],
      on: try laid(try kit.save()),
      table
    )
    let asked = await table.sites.count
    XCTAssertEqual(asked, 0)
    XCTAssertEqual(
      there.world.here?.name, "Cave"
    )
    XCTAssertEqual(
      there.here.map(\.name), ["Hermit"]
    )
    XCTAssertEqual(
      there.party.map(\.name), ["Bram"]
    )
    XCTAssertEqual(
      there.log[0].effects
        .filter { !$0.isNote }
        .map(\.receipt),
      ["Now at: Cave"]
    )
    XCTAssertEqual(
      there.world.here?.exits,
      [
        Exit(
          sign: "Crypt",
          minutes: 3,
          goal: "Crypt"
        ),
      ]
    )
    let back = try await kit.play(
      [kit.go("Crypt")], on: there
    )
    XCTAssertEqual(
      back.here.map(\.name), ["Guard"]
    )
    XCTAssertEqual(
      back.world.here?.exits.count, 1
    )
    XCTAssertTrue(
      ChatGPT.sheet(back).contains(
        "A damp stair (to Cave, 3 min)"
      )
    )
  }

  /// A turn waits for an exit that isn't
  /// ready, and the Keeper is told only what
  /// it looks like. After it, what's done is
  /// done there.
  func testWaits() async throws {
    let table = PlaceTable([
      [
        Made(
          place: PlaceKit.cave,
          sign: "A damp stair"
        ),
      ],
      [Made(place: PlaceKit.cave)],
    ])
    let save = try await kit.play(
      [
        kit.go("A damp stair"),
        kit.go("A damp stair"),
        kit.go("Cave", "again"),
        kit.search("Pool"),
      ],
      on: try kit.save(),
      table,
      [9]
    )
    let sites = await table.sites
    XCTAssertEqual(
      sites[0].need,
      .beyond(PlaceKit.crypt.exits)
    )
    XCTAssertEqual(sites.count, 2)
    XCTAssertEqual(
      sites[1].save.world.here?.name, "Cave"
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertEqual(
      save.world.here?.spots[0].searched, 1
    )
    XCTAssertEqual(
      save.world.places[0].exits[0].goal,
      "Cave"
    )
    let read = await table.requests[0]
    XCTAssertEqual(read.place, "Cave")
    XCTAssertEqual(
      read.spots.map(\.name), ["Pool"]
    )
  }

  /// Somewhere no exit leads to is made too,
  /// from a place the app doesn't know.
  func testToward() async throws {
    let table = PlaceTable([
      [Made(place: PlaceKit.cave)],
    ])
    let save = try await kit.play(
      [kit.go("the sea cave")],
      on: kit.fight.save,
      table
    )
    let sites = await table.sites
    XCTAssertEqual(
      sites.map(\.need),
      [.toward("the sea cave")]
    )
    XCTAssertEqual(
      save.world.here?.name, "Cave"
    )
    XCTAssertEqual(
      save.world.here?.exits, []
    )
  }

  /// If the Keeper's answers can't be used,
  /// the turn goes on with a plain place; if
  /// it can't be reached, the turn is kept.
  func testNoAnswer() async throws {
    let plain = try await kit.play(
      [kit.go("A damp stair")],
      on: try kit.save()
    )
    XCTAssertEqual(
      plain.world.here?.name, "A damp stair"
    )
    XCTAssertEqual(
      plain.log[0].mark?.refused,
      TurnRunner.readings
    )
    let game = kit.fight.harm.campaign(
      try kit.save()
    )
    do {
      try await kit.runner(
        [kit.go("A damp stair")],
        PlaceTable([nil])
      )
      .play("Go", in: game)
      XCTFail("No answer came")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    XCTAssertNotNil(game.save?.pending)
  }

  /// The story changed while the Keeper made
  /// the place: the turn is stale.
  func testStale() async throws {
    let gate = Gate()
    let game = kit.fight.harm.campaign(
      try kit.save()
    )
    let runner = kit.runner(
      [kit.go("A damp stair")],
      PlaceTable(gate: gate)
    )
    let turn = Task {
      try await runner.play("Go", in: game)
    }
    await gate.reached()
    game.keep(kit.fight.save)
    await gate.open()
    await gate.reached()
    await gate.open()
    let result = await turn.result
    XCTAssertThrowsError(try result.get()) {
      XCTAssertEqual(
        $0 as? TurnError, .stale
      )
    }
  }

  /// Told that they ended up elsewhere, the
  /// app takes the Keeper's word: a place
  /// they know, or one still to be made.
  func testStrayed() async throws {
    let away = try laid(try kit.save())
    for (place, name) in [
      ("the moor", nil),
      ("Crypt", "Crypt"),
    ] as [(String, String?)] {
      let table = PlaceTable(reads: [
        .changes(
          [],
          evidence: "",
          asides: Asides(place: place)
        ),
      ])
      let save = try await kit.play(
        [], on: away, table
      )
      XCTAssertEqual(
        save.world.here?.name, name
      )
      XCTAssertEqual(
        save.world.lead,
        name == nil ? place : nil
      )
    }
    var known = try away.applying([
      .place(.went("Cave", minutes: 3)),
    ])
    known = try known.applying([
      .place(.lost("crypt")),
    ])
    XCTAssertEqual(
      known.world.here?.name, "Crypt"
    )
    let sheet = ChatGPT.sheet(
      try away.applying([
        .place(.lost("the moor")),
      ])
    )
    XCTAssertTrue(
      sheet.contains("Place: the moor")
    )
  }

  /// The one the player goes on as is where
  /// they were left.
  func testHeirAway() throws {
    var save = try laid(try kit.save())
    save = try save.applying([
      .place(.went("Cave", minutes: 3)),
    ])
    XCTAssertEqual(
      save.person("Guard")?.haunt, "crypt"
    )
    let gone = try save.applying([
      .enter(Newcomer(name: "Guard")),
      .leave("Guard"),
    ])
    XCTAssertNil(gone.person("Guard")?.haunt)
    save.suggestions = []
    save.lives.fallen = [
      Fallen(name: "Mara", how: "A cut."),
    ]
    _ = try save.take(.follow("Guard"))
    XCTAssertEqual(
      save.world.here?.name, "Crypt"
    )
    XCTAssertEqual(save.here, [])
    XCTAssertEqual(
      save.person("Mara")?.haunt, "cave"
    )
  }
}
