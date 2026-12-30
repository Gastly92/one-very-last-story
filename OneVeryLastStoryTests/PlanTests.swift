@testable import OneVeryLastStory
import XCTest

/// A plan that would end a foe outright: the
/// Keeper agrees, or the judge settles it.
@MainActor
final class PlanTests: XCTestCase {
  private let fight = FightKit()

  private var ending: Blow {
    var blow = fight.blow("Guard", nil)
    blow.spare = 6
    return blow
  }

  private func table(
    _ answer: Defense.Answer,
    _ ends: [Ruling?] = []
  ) -> FightTable {
    FightTable(
      wards: [
        fight.met("GUARD", "Orders", answer),
      ],
      ends: ends
    )
  }

  /// The Keeper finds no defense either:
  /// they fall, whatever their layers, and
  /// no one else is asked.
  func testAgreed() async throws {
    let table = table(.through)
    let save = try await fight.fought(
      [ending], table, []
    )
    XCTAssertTrue(save.here[0].isDown)
    XCTAssertEqual(
      save.log.last?.hits?.map(\.summary),
      ["Guard · A cut: deadly"]
    )
    let claims = await table.claims
    XCTAssertTrue(claims.isEmpty)
    let asked = await table.requests.first
    XCTAssertEqual(
      asked?.foes.map(\.isFinal), [true]
    )
  }

  /// The judge sides with the plan, though
  /// the Keeper read them as immune.
  func testJudged() async throws {
    let table = table(.immune, [.narrator])
    let save = try await fight.fought(
      [ending], table, []
    )
    XCTAssertTrue(save.here[0].isDown)
    let claims = await table.claims
    XCTAssertEqual(
      claims.map(\.message), ["I swing"]
    )
  }

  /// The judge doesn't, or can't be read:
  /// the blow rolls its spare die against
  /// the Keeper's defense.
  func testDenied() async throws {
    let rulings: [[Ruling?]] = [
      [.review], [],
    ]
    for ends in rulings {
      let save = try await fight.fought(
        [ending],
        table(.die(4), ends),
        [5, 1]
      )
      XCTAssertEqual(
        save.here[0].layers.map(\.now),
        [3, 1]
      )
      XCTAssertEqual(
        save.log.last?.mark?.notes?.count,
        ends.isEmpty ? 2 : nil
      )
    }
    XCTAssertEqual(
      fight.blow("Guard", nil).spared.die, 12
    )
  }

  /// The sample's reviewer lets no plan end
  /// anyone.
  func testSample() async throws {
    let claim = Claim(
      save: fight.save,
      message: "I drop on them.",
      text: [],
      target: Target(
        who: "Guard",
        what: "a cut",
        layers: [],
        items: [],
        isFinal: true
      )
    )
    let ends = try await finishing(
      claim, SampleReviewer()
    )
    XCTAssertFalse(ends)
  }

  private func finishing(
    _ claim: Claim,
    _ judge: any Reviewer
  ) async throws -> Bool {
    try await judge.finishing(claim)
  }

  /// "Through" by a layer they don't have,
  /// twice, is no agreement: the judge is
  /// asked, and when it finds a defense the
  /// blow is rolled against a plain one.
  func testUnreadAgreement() async throws {
    let bad = fight.met(
      "Guard", "Cape", .through
    )
    let table = FightTable(
      wards: [bad, bad], ends: [.review]
    )
    let save = try await fight.fought(
      [ending], table, [5, 1]
    )
    XCTAssertEqual(
      save.here[0].layers.map(\.now), [0, 4]
    )
    let claims = await table.claims
    XCTAssertEqual(claims.count, 1)
  }

  /// With no answer the turn is kept, and
  /// goes on once there's one.
  func testUnreached() async throws {
    let game = fight.harm.campaign(
      fight.save
    )
    let ward = fight.met(
      "Guard", "Helm", .die(4)
    )
    let table = FightTable(
      wards: [ward, ward],
      ends: [nil, .narrator]
    )
    let runner = fight.runner(
      [fight.finish([ending])],
      table,
      FakeDie([])
    )
    do {
      try await runner.play(
        "I swing", in: game
      )
      XCTFail("No answer came")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    XCTAssertNotNil(game.save?.pending)
    try await runner.resume(game)
    XCTAssertEqual(
      game.save?.here[0].isDown, true
    )
  }
}
