@testable import OneVeryLastStory
import XCTest

/// Companions' changes when the judge
/// keeps the review's reading: a
/// companion's roll cost stays paid, a
/// hand-over is never split, and a blank
/// companion name is refused.
@MainActor
final class PartyJudgeTests: XCTestCase {
  private let arrow = "arrow"

  /// The sample's character with five
  /// arrows, and Bram with two.
  private var save: Save {
    var stocked = Save.start()
    stocked.items.append(
      Stack(item: arrow, count: 5)
    )
    stocked.party = [
      Companion(
        name: "Bram",
        items: [Stack(item: arrow, count: 2)]
      ),
    ]
    return stocked
  }

  /// A turn staged as `stages`.
  private func turn(
    _ stages: [Stage]
  ) -> Pending {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = stages
    return pending
  }

  /// Bram's shot costs him an arrow, and
  /// the narrator and the review differ on
  /// the character's wound: the review's
  /// wound lands, and Bram's arrow is paid
  /// exactly once.
  func testCompanionCost() throws {
    let cost = Effect.ally(
      "Bram", .use(item: arrow, count: 1)
    )
    let pending = turn(
      [
        Stage(
          action: "shoot",
          effects: [cost],
          isCost: true
        ),
        Stage(
          action: "hit", effects: [.hurt(1)]
        ),
      ]
    )
    let kept = try XCTUnwrap(
      TurnRunner.staging(
        [.hurt(2)], of: pending, save
      )
    )
    XCTAssertEqual(
      kept.effects, [cost, .hurt(2)]
    )
    let after = try save.applying(
      kept.effects
    )
    XCTAssertEqual(after.health, 8)
    XCTAssertEqual(
      after.party.first?.items.first?.count,
      1
    )
  }

  /// The narrator hands Bram two arrows.
  /// A review that reads one can't replace
  /// the character's side alone (it would
  /// make an arrow), so the narrator's
  /// changes stand; one that differs only
  /// on a wound keeps the hand-over whole.
  func testHandOver() throws {
    let give: [Effect] = [
      .use(item: arrow, count: 2),
      .ally(
        "Bram", .add(item: arrow, count: 2)
      ),
    ]
    let pending = turn(
      [Stage(action: "give", effects: give)]
    )
    XCTAssertTrue(
      TurnRunner.halves(
        [.use(item: arrow, count: 1)],
        pending,
        save
      )
    )
    XCTAssertNil(
      TurnRunner.staging(
        [.use(item: arrow, count: 1)],
        of: pending,
        save
      )
    )
    let hurt = try XCTUnwrap(
      TurnRunner.staging(
        [
          .use(item: arrow, count: 2),
          .hurt(1),
        ],
        of: pending,
        save
      )
    )
    let after = try save.applying(
      hurt.effects
    )
    XCTAssertEqual(after.count(of: arrow), 3)
    XCTAssertEqual(
      after.party.first?.items.first?.count,
      4
    )
    XCTAssertEqual(after.health, 9)
  }

  /// The character gives Bram an arrow
  /// and is hurt; Bram's shot then costs
  /// him one, and he leaves. A review that
  /// differs only on the wound can't be
  /// staged around his cost without
  /// dropping the gift and his leaving, so
  /// the narrator's whole turn stands.
  func testAcrossCost() {
    let cost = Effect.ally(
      "Bram", .use(item: arrow, count: 1)
    )
    let pending = turn(
      [
        Stage(
          action: "give",
          effects: [
            .use(item: arrow, count: 1),
            .ally(
              "Bram",
              .add(item: arrow, count: 1)
            ),
            .hurt(1),
          ]
        ),
        Stage(
          action: "shoot",
          effects: [cost],
          isCost: true
        ),
        Stage(
          action: "part",
          effects: [.leave("Bram")]
        ),
      ]
    )
    XCTAssertNoThrow(
      try save.applying(pending.effects)
    )
    XCTAssertNil(
      TurnRunner.staging(
        [
          .use(item: arrow, count: 1),
          .hurt(2),
        ],
        of: pending,
        save
      )
    )
  }

  /// A change with no `who` is the
  /// character's own; a blank `who` is
  /// refused, never taken for the
  /// character.
  func testBlankWho() throws {
    let decoder = JSONDecoder()
    let own = try decoder.decode(
      ToolEffect.self,
      from: Data(
        """
        {"kind": "use", "item": "arrow",
        "amount": 1}
        """.utf8
      )
    )
    XCTAssertEqual(
      try own.effect(),
      .use(item: arrow, count: 1)
    )
    for kind in ["use", "add", "move"] {
      let blank = try decoder.decode(
        ToolEffect.self,
        from: Data(
          """
          {"kind": "\(kind)", "who": " ",
          "item": "arrow", "amount": 1}
          """.utf8
        )
      )
      XCTAssertThrowsError(
        try blank.effect()
      ) {
        XCTAssertEqual(
          $0 as? ToolError, .invalid(kind)
        )
      }
    }
  }
}
