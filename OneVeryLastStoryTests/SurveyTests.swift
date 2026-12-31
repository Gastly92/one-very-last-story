@testable import OneVeryLastStory
import XCTest

/// Places made while the player reads.
@MainActor
final class SurveyTests: XCTestCase {
  private let kit = PlaceKit()

  private let behind = [
    Made(
      place: PlaceKit.cave,
      sign: "a damp stair"
    ),
  ]

  /// Between turns the Keeper makes the
  /// place the story is in, then what lies
  /// behind its exits; with nothing left to
  /// make, it's asked nothing.
  func testMakes() async throws {
    let game = kit.fight.harm.campaign(
      kit.fight.save
    )
    let table = PlaceTable([
      [Made(place: PlaceKit.crypt)],
      behind,
    ])
    let runner = kit.runner([], table)
    let left = await runner.survey(game)
    XCTAssertNil(left)
    let world = try XCTUnwrap(
      game.save?.world
    )
    XCTAssertEqual(world.here?.name, "Crypt")
    XCTAssertEqual(
      world.exit("a damp stair")?.goal,
      "Cave"
    )
    XCTAssertFalse(world.knows("Cave"))
    XCTAssertNil(world.exit("Cave"))
    XCTAssertNil(world.next)
    let needs = await table.sites
      .map(\.need)
    XCTAssertEqual(
      needs,
      [.here, .beyond(PlaceKit.crypt.exits)]
    )
    // It isn't told of what they can't see.
    let sheet = ChatGPT.sheet(
      try XCTUnwrap(game.save)
    )
    XCTAssertFalse(sheet.contains("Cave"))
    XCTAssertFalse(sheet.contains("ring"))
  }

  /// A place that's walked in on is filled
  /// in; an answer that can't be used leaves
  /// it for later, as does none.
  func testFills() async throws {
    let start = try kit.save(
      in: PlaceKit.bare
    )
    let game = kit.fight.harm.campaign(start)
    let scripts: [[[Made]?]] = [[], [nil]]
    for script in scripts {
      let runner = kit.runner(
        [], PlaceTable(script)
      )
      _ = await runner.survey(game)
      XCTAssertEqual(game.save, start)
    }
    _ = await kit.runner(
      [],
      PlaceTable([
        [Made(place: PlaceKit.crypt)], nil,
      ])
    )
    .survey(game)
    let place = try XCTUnwrap(
      game.save?.world.here
    )
    XCTAssertEqual(
      place.spots, PlaceKit.crypt.spots
    )
  }

  /// One made while a turn was played goes
  /// in once it's over, and the turn didn't
  /// wait.
  func testDuringTurn() async throws {
    let gate = Gate()
    let game = kit.fight.harm.campaign(
      try kit.save()
    )
    let stage = Backstage()
    let table = PlaceTable(
      [behind], gate: gate
    )
    let runner = kit.runner([], table)
    _ = await stage.run(
      { game.keep(try self.kit.save()) },
      with: runner,
      in: game
    )
    await gate.reached()
    var busy = try kit.save()
    busy.pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    game.keep(busy)
    await gate.open()
    await stage.survey?.value
    XCTAssertEqual(game.save, busy)
    _ = await stage.run(
      { game.keep(try self.kit.save()) },
      with: runner,
      in: game
    )
    await stage.survey?.value
    XCTAssertEqual(
      game.save?.world.places.map(\.name),
      ["Crypt", "Cave"]
    )
  }

  /// The narrator reads where they are now
  /// among the turn's changes.
  func testNarratorHears() throws {
    let save = try kit.save()
    var turn = Pending(
      id: "t", start: 0, message: "Go"
    )
    turn.stages = [
      Stage(
        action: "go",
        effects: [
          .place(.laid(PlaceKit.cave)),
          .place(.went("Cave", minutes: 0)),
        ],
        isCost: true
      ),
    ]
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: turn,
        staged: try save.applying(
          turn.effects
        ),
        telling: Telling()
      )
    )
    XCTAssertTrue(
      prompt.contains(
        "Changes: Now at: Cave\n"
      )
    )
  }

  private func fits(
    _ need: Site.Need,
    _ made: [Setting],
    _ save: Save,
    lead: String? = nil
  ) -> Int {
    Survey(
      need: need, lead: lead, made: made
    )
    .fitting(save).count
  }

  /// Nothing the story has settled since is
  /// changed.
  func testFits() throws {
    var save = try kit.save()
    save.world.lay(Place(name: "Attic"))
    let bare = try kit.save(
      in: PlaceKit.bare
    )
    let none = kit.fight.save
    let some = [
      Setting.laid(PlaceKit.crypt),
    ]
    XCTAssertEqual(
      fits(.here, some, none), 1
    )
    XCTAssertEqual(
      fits(.here, some, save), 0
    )
    XCTAssertEqual(
      fits(.here, some, none, lead: "Moor"),
      0
    )
    let fill = Site.Need.filling(
      PlaceKit.bare
    )
    XCTAssertEqual(fits(fill, some, bare), 1)
    XCTAssertEqual(fits(fill, some, save), 0)
    let door = Door(
      origin: "Crypt", sign: "A damp stair"
    )
    let cave = Setting.laid(
      PlaceKit.cave,
      behind: door,
      instead: "Attic"
    )
    let need = Site.Need.beyond([])
    XCTAssertEqual(
      fits(need, [cave, some[0]], save), 1
    )
    // Someone else had the attic meanwhile.
    XCTAssertEqual(
      fits(need, [cave], try kit.save()), 0
    )
    var told = save
    told.intro = ["They speak of the attic."]
    XCTAssertEqual(
      fits(need, [cave], told), 0
    )
    let through = try save.applying([
      .place(cave),
    ])
    XCTAssertEqual(
      fits(need, [cave], through), 0
    )
  }

  /// Landing in a story that's gone, or in a
  /// turn, changes nothing.
  func testLand() throws {
    let start = try kit.save()
    let game = kit.fight.harm.campaign(start)
    let runner = kit.runner([], PlaceTable())
    runner.land(
      Survey(
        need: .here, lead: nil, made: []
      ),
      in: game
    )
    XCTAssertEqual(game.save, start)
  }
}
