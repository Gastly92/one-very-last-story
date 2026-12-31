@testable import OneVeryLastStory
import XCTest

/// Deaths at the edges: no one left, a
/// shared name, a full party, and whoever
/// looked for a way back dying too.
@MainActor
final class LivesEdgeTests: XCTestCase {
  private let kit = LivesKit()

  private var final: LivesTable {
    LivesTable(
      fates: [
        Fate(isDead: true, reason: "Why?"),
      ]
    )
  }

  private func campaign(
    _ save: Save
  ) -> Campaign {
    kit.fight.harm.campaign(save)
  }

  /// Bram looking for the way back.
  private func seeking() throws -> Campaign {
    var save = kit.mourning(kit.way)
    _ = try save.take(.seek("Bram"))
    return campaign(save)
  }

  /// With no one to go on as, or to look for
  /// a way, the story ends as it did; a
  /// crowd, or someone out of the fight,
  /// isn't anyone to go on as.
  func testNoOneLeft() async throws {
    var start = kit.save
    start.party = []
    var hounds = kit.fight.guardsman
    hounds.count = 3
    var spent = FightKit.sheet(
      "Ilse", [Layer("Nerve", 4)]
    )
    spent.layers[0].now = 0
    start.others = [hounds, spent]
    let save = try await kit.play(
      kit.death(nil),
      final,
      in: campaign(start)
    )
    XCTAssertNil(save.crossroads)
    XCTAssertNotNil(save.footer)
    XCTAssertEqual(
      save.journal.last?.name, "The fallen"
    )
  }

  /// Someone else has the name already.
  func testSharedName() async throws {
    let save = try await kit.play(
      kit.death("Guard"),
      final,
      in: campaign(kit.save)
    )
    XCTAssertEqual(
      save.crossroads?.name, "Guard 2"
    )
  }

  /// With the party full, whoever sought the
  /// way is still there; and the fallen are
  /// never let go of.
  func testCrowded() throws {
    var save = kit.mourning(kit.way)
    _ = try save.take(.seek("Bram"))
    save = try save.applying(
      [.leave("Mara")]
        + (0..<Save.known).flatMap {
          [
            Effect.enter(
              Newcomer(name: "A\($0)")
            ),
            .ally(
              "A\($0)",
              .add(item: "hat", count: 1)
            ),
            .leave("A\($0)"),
          ]
        }
    )
    XCTAssertNotNil(save.person("Mara"))
    save.party = (0..<Companion.most).map {
      FightKit.sheet(
        "B\($0)", [Layer("Nerve", 4)]
      )
    }
    save = try save.applying(
      [.soul(.back("Mara"))]
    )
    save.reckon(
      Ending(
        text: [], suggestions: [], scene: 0
      ),
      after: Pending(
        id: "a", start: 0, message: ""
      )
    )
    XCTAssertEqual(save.title, "Mara")
    XCTAssertFalse(save.isAlly("Bram"))
    XCTAssertNotNil(save.person("Bram"))
  }

  /// The save keeps it all.
  func testKept() throws {
    var save = kit.mourning(kit.way)
    _ = try save.take(.seek("Bram"))
    save.pending = Pending(
      id: "a", start: 0, message: ""
    )
    save.pending?.way = kit.way
    save.log = [
      Entry(
        id: "b",
        message: "",
        rolls: [],
        text: [],
        effects: [
          .soul(.back("Mara")),
          .soul(.lost("Mara")),
        ]
      ),
    ]
    let read = try JSONDecoder().decode(
      Save.self,
      from: JSONEncoder().encode(save)
    )
    XCTAssertEqual(read, save)
  }
  /// Whoever seeks it may die of it: the
  /// one they brought back goes on.
  func testDiesForIt() async throws {
    let game = try seeking()
    let save = try await kit.play(
      [kit.revive()] + kit.death(),
      LivesTable(
        [kit.risen()],
        fates: [
          Fate(isDead: true, reason: ""),
        ]
      ),
      in: game
    )
    XCTAssertEqual(save.title, "Mara")
    XCTAssertFalse(save.isOver)
    XCTAssertNil(save.crossroads)
    XCTAssertTrue(save.isFallen("Bram"))
    XCTAssertTrue(save.party.isEmpty)
    XCTAssertEqual(
      save.person("Bram")?.isDown, true
    )
  }

  /// If they die before that, someone who
  /// was there may still look for it.
  func testPassedOn() async throws {
    let game = try seeking()
    var start = try XCTUnwrap(game.save)
    start.party = [
      FightKit.sheet(
        "Ilse", [Layer("Nerve", 4)]
      ),
    ]
    game.keep(start)
    let table = LivesTable(
      fates: [
        Fate(
          isDead: true,
          reason: "",
          way: kit.way
        ),
      ]
    )
    var save = try await kit.play(
      kit.death(), table, in: game
    )
    let asked = await table.requests.first
    XCTAssertEqual(asked?.isGrave, false)
    XCTAssertEqual(
      save.crossroads?.name, "Bram"
    )
    XCTAssertNil(save.crossroads?.way)
    _ = try save.take(.follow("Ilse"))
    XCTAssertEqual(save.search?.name, "Mara")
    XCTAssertEqual(save.title, "Ilse")
  }

  /// Hours until two days, then days, a
  /// started one counted.
  func testTime() {
    XCTAssertEqual(
      [0, 60, 61, 2879, 2880, 4400]
        .map(Way.time),
      [
        "1 hour", "1 hour", "2 hours",
        "48 hours", "2 days", "4 days",
      ]
    )
    XCTAssertEqual(
      kit.save.title, "Character"
    )
    XCTAssertEqual(Path.end.label, "End it")
  }

  /// The sample goes on from where it was.
  func testSample() async throws {
    let game = kit.fight.harm.campaign(
      kit.mourning(nil)
    )
    let runner = TurnRunner(
      narrator: ModelNarrator(
        model: SampleModel(pace: .zero)
      ),
      reviewer: SampleReviewer(),
      store: FakeStore()
    )
    try await runner.choose(
      .follow("Bram"), in: game
    )
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.log.last?.text.last,
      Sample.beat(0).text
    )
    XCTAssertEqual(
      save.suggestions, Sample.labels(0)
    )
  }

  /// A sheet for a story that changed
  /// meanwhile is dropped.
  func testStaleChoice() async {
    var start = kit.mourning(nil)
    start.party[0].layers = []
    let game = campaign(start)
    let gate = Gate()
    let runner = kit.fight.runner(
      [], SlowKeeper(gate: gate), FakeDie([])
    )
    let work = Task {
      await TurnRunner.run {
        try await runner.choose(
          .follow("Bram"), in: game
        )
      }
    }
    await gate.reached()
    game.keep(kit.save)
    await gate.open()
    let problem = await work.value
    XCTAssertEqual(
      problem, TurnProblem(TurnError.stale)
    )
    XCTAssertEqual(game.save, kit.save)
  }
}
