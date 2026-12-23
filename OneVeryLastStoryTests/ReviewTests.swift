@testable import OneVeryLastStory
import XCTest

/// The reviewer reads each finished turn
/// before it's saved.
@MainActor
final class ReviewTests: XCTestCase {
  private let kit = TurnKit()

  private func ending(
    _ text: String
  ) -> Ending {
    Ending(
      text: [text],
      suggestions: ["Go"],
      scene: 0
    )
  }

  /// The story spends gold with no change
  /// proposed: the narrator corrects it, and
  /// the spend is saved once.
  func testNarratedSpendWithoutChange()
    async throws {
    let game = kit.campaign()
    let paid = "You pay the guard 2 gold."
    let spend = Effect.spendGold(2)
    let narrator = ScriptNarrator(
      [.finish(ending(paid))],
      fixes: [
        Correction(
          effects: [spend], text: [paid]
        ),
      ]
    )
    let reviewer = ScriptReviewer([
      .changes([spend], evidence: paid),
      .changes([spend], evidence: paid),
    ])
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Pay", in: game)
    XCTAssertEqual(game.save?.gold, 3)
    XCTAssertEqual(
      game.save?.log.last?.effects, [spend]
    )
    let reviewed = await narrator.reviewed
    XCTAssertEqual(reviewed, [[spend]])
    let evidence = await narrator.evidence
    XCTAssertEqual(evidence, [paid])
  }

  /// A change the story doesn't show is
  /// dropped by the correction.
  func testExtraChangeIsDropped()
    async throws {
    let game = kit.campaign()
    let text = "You look around."
    let narrator = ScriptNarrator(
      [
        .stage(
          action: "loot",
          effects: [.gainGold(5)]
        ),
        .finish(ending(text)),
      ],
      fixes: [
        Correction(
          effects: [], text: [text]
        ),
      ]
    )
    let reviewer = ScriptReviewer([
      .changes([], evidence: text),
      .changes([], evidence: text),
    ])
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Look", in: game)
    XCTAssertEqual(game.save?.gold, 5)
    XCTAssertEqual(
      game.save?.log.last?.effects, []
    )
  }

  /// Still disagreeing after the correction,
  /// with the judge unreachable: only the
  /// turn, its rolls and its cost are kept,
  /// and a retry rolls nothing again.
  func testDisputeKeepsTheTurn()
    async throws {
    let game = kit.campaign()
    let before = try XCTUnwrap(game.save)
    let torch = Effect.add(
      item: "torch", count: 1
    )
    let wrong = ScriptReviewer(
      [
        .changes([torch], evidence: "torch"),
        .changes([torch], evidence: "torch"),
      ],
      rulings: [nil]
    )
    await kit.refuse(
      "Sneak and shoot",
      in: game,
      with: ShootNarrator(),
      as: ReviewDown(),
      die: FakeDie([15, 3]),
      reviewer: wrong
    )
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertEqual(pending.rolls.count, 2)
    XCTAssertEqual(
      pending.effects, [ShootNarrator.arrow]
    )
    XCTAssertEqual(
      game.save?.log, before.log
    )
    XCTAssertEqual(kit.arrows(game), 5)
    let none = FakeDie([])
    try await kit
      .runner(ShootNarrator(), none)
      .resume(game)
    XCTAssertEqual(none.rolls, 0)
    XCTAssertEqual(kit.arrows(game), 4)
  }

  /// A correction can add changes, but a
  /// roll's cost stays.
  func testCorrectionKeepsTheCost()
    async throws {
    let game = kit.campaign()
    let arrow = ShootNarrator.arrow
    let found = Effect.gainGold(3)
    let narrator = ScriptNarrator(
      [
        kit.shot,
        .finish(ending("You find 3 gold.")),
      ],
      fixes: [
        Correction(
          effects: [found],
          text: ["You find 3 gold."]
        ),
      ]
    )
    let both = Review.changes(
      [arrow, found], evidence: "gold"
    )
    let reviewer = ScriptReviewer([
      both, both,
    ])
    try await kit
      .runner(
        narrator,
        FakeDie([9]),
        reviewer: reviewer
      )
      .play("Shoot", in: game)
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(game.save?.gold, 8)
  }

  /// A correction the ledger refuses spends
  /// the narrator's one try, and its
  /// changes aren't saved: the judge
  /// settles the turn at once, here keeping
  /// the review's.
  func testRefusedCorrection() async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator(
      [.finish(ending("Rich!"))],
      fixes: [
        Correction(
          effects: [.spendGold(50)],
          text: ["Rich!"]
        ),
      ]
    )
    let reviewer = ScriptReviewer(
      [
        .changes(
          [.gainGold(1)], evidence: ""
        ),
      ],
      rulings: [.review]
    )
    try await kit.runner(
      narrator, reviewer: reviewer
    )
    .play("Rich", in: game)
    XCTAssertEqual(game.save?.gold, 6)
    XCTAssertNil(game.save?.pending)
    let reviews = await reviewer.requests
    XCTAssertEqual(reviews.count, 1)
  }

  /// The reviewer gets the story, rolls and
  /// starting state, not the proposals.
  func testWhatTheReviewerSees()
    async throws {
    let game = kit.campaign()
    let reviewer = ScriptReviewer([
      .changes(
        [ShootNarrator.arrow], evidence: ""
      ),
    ])
    try await kit
      .runner(
        ShootNarrator(),
        FakeDie([15, 3]),
        reviewer: reviewer
      )
      .play("Sneak and shoot", in: game)
    let requests = await reviewer.requests
    let seen = try XCTUnwrap(requests.first)
    XCTAssertEqual(
      seen.message, "Sneak and shoot"
    )
    XCTAssertEqual(
      seen.rolls.map(\.label),
      [
        "Sneak behind the wall",
        "Shoot the guard",
      ]
    )
    XCTAssertEqual(seen.text, ["Miss."])
    XCTAssertEqual(
      seen.layers.map(\.now), [10]
    )
    XCTAssertEqual(
      seen.items.first,
      Stack(.gold, count: 5)
    )
    XCTAssertEqual(
      seen.items.last,
      Stack(item: "arrow", count: 5)
    )
    XCTAssertEqual(seen.answers, [])
  }

  /// A reviewer that can't be reached keeps
  /// the turn and its draft; a retry reviews
  /// it without rolling again.
  func testReviewerDown() async throws {
    let game = kit.campaign()
    await kit.refuse(
      "Sneak and shoot",
      in: game,
      with: ShootNarrator(),
      as: ReviewDown(),
      die: FakeDie([15, 3]),
      reviewer: ScriptReviewer([nil])
    )
    XCTAssertNotNil(
      game.save?.pending?.draft
    )
    let none = FakeDie([])
    try await kit
      .runner(ShootNarrator(), none)
      .resume(game)
    XCTAssertEqual(none.rolls, 0)
    XCTAssertEqual(kit.arrows(game), 4)
  }
}
