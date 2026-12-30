@testable import OneVeryLastStory
import XCTest

/// A corrected turn still ends on the blows
/// it was settled to: whoever they hit is
/// still there, on the same side.
@MainActor
final class HurtFixTests: XCTestCase {
  private let fight = FightKit()
  private let loot = Effect.add(
    item: "coin", count: 1
  )

  /// `start` after a turn that finds a coin
  /// the Keeper doesn't read, stages
  /// `extra`, ends on a blow for Hounds, and
  /// is corrected to `fixed`.
  private func corrected(
    to fixed: [Effect],
    extra: [Effect] = [],
    on start: Save? = nil
  ) async throws -> Save {
    let game = fight.harm.campaign(
      start ?? fight.save
    )
    let ward = fight.met(
      "Hounds", "Hide", .die(4)
    )
    let table = FightTable(
      wards: [ward, ward],
      sheets: [
        [
          FightKit.sheet(
            "Hounds", [Layer("Hide", 9)]
          ),
        ],
      ]
    )
    let runner = TurnRunner(
      narrator: ScriptNarrator(
        [
          .stage(
            action: "loot",
            effects: [loot] + extra
          ),
          fight.finish(
            [fight.blow("Hounds")]
          ),
        ],
        fixes: [
          Correction(
            effects: fixed, text: ["Again."]
          ),
        ]
      ),
      reviewer: table,
      store: fight.harm.kit.store,
      cast: FakeDie([6, 1]).cast,
      now: TurnKit.still,
      roll: FakeDie([]).roll
    ) { "turn" }
    try await runner.play("Go", in: game)
    return try XCTUnwrap(game.save)
  }

  /// Someone the blow itself brought in
  /// stays, though the correction left them
  /// out, and is hurt.
  func testArrivalStays() async throws {
    let save = try await corrected(to: [])
    XCTAssertEqual(
      save.here.map(\.name),
      ["Guard", "Hounds"]
    )
    XCTAssertEqual(
      save.here[1].layers.map(\.now), [4]
    )
    XCTAssertEqual(
      save.log.last?.text, ["Again."]
    )
    XCTAssertEqual(
      save.log.last?.effects.map(\.receipt),
      ["Hounds", "Hide −5 (Hounds)"]
    )
  }

  /// So does someone who had left and came
  /// back this turn, as they were.
  func testReturnStays() async throws {
    var start = fight.save
    var hounds = FightKit.sheet(
      "Hounds", [Layer("Hide", 9)]
    )
    hounds.isAway = true
    start.others.append(hounds)
    let save = try await corrected(
      to: [],
      extra: [
        .enter(Newcomer(name: "hounds")),
      ],
      on: start
    )
    XCTAssertEqual(
      save.here.last?.layers.map(\.now), [4]
    )
  }

  /// A correction that sends them away, has
  /// them join the character, or that the
  /// ledger refuses can't be used: the
  /// turn stands as told.
  func testRefused() async throws {
    let come = Effect.enter(
      Newcomer(name: "Hounds")
    )
    for fixed in [
      [come, .leave("Hounds")],
      [.join("Hounds")],
      [.use(item: "moon", count: 1)],
    ] as [[Effect]] {
      let save = try await corrected(
        to: fixed
      )
      XCTAssertEqual(
        save.log.last?.text, ["Steel."]
      )
      XCTAssertEqual(
        save.here.last?.layers.map(\.now),
        [4]
      )
    }
  }

  /// People who can't be brought back, as
  /// too many are there now, end it too.
  func testNoRoom() {
    var told = Pending(
      id: "t", start: 0, message: "Go"
    )
    told.stages = [
      Stage(
        action: "a",
        effects: [
          .enter(Newcomer(name: "Hounds")),
        ]
      ),
    ]
    told.draft = fight.harm.ending()
    told.draft?.strikes = [
      fight.blow("Hounds"),
    ]
    var next = told
    next.stages = [
      Stage(
        action: "a",
        effects: (2...Companion.most).map {
          .enter(Newcomer(name: "c\($0)"))
        }
      ),
    ]
    XCTAssertFalse(
      next.keepHurt(of: told, on: fight.save)
    )
  }
}
