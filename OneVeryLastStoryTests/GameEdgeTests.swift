@testable import OneVeryLastStory
import XCTest

/// Games beside the rest of a turn: who
/// plays, a second game, other rolls, a
/// search, a correction.
@MainActor
final class GameEdgeTests: XCTestCase {
  private let kit = GameKit()

  private typealias Kit = GameKit

  /// Someone new comes in with it, on a
  /// sheet, and a name for the character
  /// isn't someone else.
  func testNewcomer() async throws {
    var table = Table(
      game: "Dice",
      others: ["player", "Rosa"]
    )
    table.stakes = [
      Stake(
        who: "Player",
        what: Kit.gold,
        count: 1
      ),
    ]
    table.isAgreed = true
    let next = try await kit.play(
      [
        Kit.set(table),
        Kit.settle(.other("player")),
      ],
      on: kit.save()
    )
    XCTAssertEqual(
      next.person("Rosa")?.isMade, true
    )
    XCTAssertEqual(
      next.games.past.map(\.who), ["rosa"]
    )
    XCTAssertEqual(Kit.count(next), 5)
  }

  /// A second game in the same turn is set
  /// after the first is over.
  func testAgain() async throws {
    let next = try await kit.play(
      [
        Kit.set(Kit.lots),
        Kit.settle(),
        Kit.set(Kit.lots, "b"),
        Kit.set(Kit.lots, "b"),
        Kit.settle(nil, "b"),
      ],
      on: kit.save(),
      [9, 1, 1, 9]
    )
    XCTAssertEqual(
      next.log.last?.rolls.count, 2
    )
    XCTAssertEqual(Kit.count(next), 5)
    XCTAssertEqual(next.games.past.count, 2)
  }

  /// A draw isn't the turn's view of the
  /// play: the first try after it is.
  func testPlay() async throws {
    let next = try await kit.play(
      [
        Kit.set(Kit.lots),
        Kit.settle(),
        .roll(
          Request(
            action: "jump",
            target: 5,
            tries: [
              Request.Try(label: "Jump"),
            ],
            play: 3
          )
        ),
      ],
      on: kit.save()
    )
    XCTAssertEqual(
      next.log.last?.rolls.map(\.play),
      [nil, 3]
    )
  }

  /// What a game hands over isn't what a
  /// search found, though it's the same
  /// kind of thing.
  func testLoot() async throws {
    var save = try kit.save()
    var guardsman = FightKit().guardsman
    guardsman.secrets = [
      Secret(
        stack: Stack(.gold, count: 3),
        target: 1
      ),
    ]
    save.others[0] = guardsman
    let next = try await kit.play(
      [
        .search(
          Frisk(
            action: "frisk",
            who: "Guard",
            attempt: Request.Try(
              label: "Frisk"
            )
          )
        ),
        Kit.set(Kit.lots),
        Kit.settle(),
        .stage(
          action: "pay",
          effects: [
            .use(item: Kit.gold, count: 1),
          ]
        ),
      ],
      on: save,
      [9, 9, 1]
    )
    XCTAssertEqual(Kit.count(next), 6)
    XCTAssertEqual(
      Kit.count(next, of: "Guard"), 3
    )
  }

  /// A game between the turn's own changes
  /// doesn't keep it from being corrected;
  /// what it handed over does, like any
  /// cost.
  func testSplit() {
    let own = Stage(
      action: "a",
      effects: [
        .add(item: "rope", count: 1),
      ]
    )
    func around(
      _ effects: [Effect]
    ) -> Bool {
      TurnRunner.stages(
        [
          own,
          Stage(
            action: "game",
            effects: effects,
            isCost: true
          ),
          own,
        ],
        fixed: []
      ) != nil
    }
    XCTAssertTrue(
      around([.game(.set(Kit.lots))])
    )
    XCTAssertFalse(
      around([
        .game(.stop),
        .add(item: "gold", count: 1),
      ])
    )
  }

  /// A change of a game reads back as it
  /// was, and never shows the answer.
  func testEffects() throws {
    for play in [
      .set(Kit.riddle), .stop,
      .over(
        Outcry(
          game: "Lots", winner: .nobody
        )
      ),
    ] as [Play] {
      let effect = Effect.game(play)
      XCTAssertEqual(
        try JSONDecoder().decode(
          Effect.self,
          from: JSONEncoder().encode(effect)
        ),
        effect
      )
      XCTAssertEqual(
        ToolEffect(effect).kind, "game"
      )
      XCTAssertFalse(
        effect.receipt.contains("echo")
      )
    }
  }
}
