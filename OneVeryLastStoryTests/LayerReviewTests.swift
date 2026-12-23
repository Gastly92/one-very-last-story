@testable import OneVeryLastStory
import XCTest

/// Layers in the review: what agrees with
/// the narrator's changes, and where the
/// judge's reading puts the layers the
/// narrator gained or lost.
@MainActor
final class LayerReviewTests: XCTestCase {
  private let gold = Effect.add(
    item: "gold", count: 1
  )
  private let ward = Effect.layer(
    .gain(layer: "Ward", amount: 4)
  )
  private let shed = Effect.layer(
    .lose(layer: "Mail")
  )

  /// Mail over a coat over grit.
  private var save: Save {
    var start = Save.start()
    start.layers = [
      Layer("Mail", 3), Layer("Coat", 2),
      Layer("Grit", 5),
    ]
    return start
  }

  private func hurt(
    _ layer: String,
    _ amount: Int
  ) -> Effect {
    .layer(
      .hurt(layer: layer, amount: amount)
    )
  }

  private func turn(
    _ effects: [Effect],
    cost: [Effect] = []
  ) -> Pending {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(action: "a", effects: effects),
    ]
    if !cost.isEmpty {
      pending.stages.append(
        Stage(
          action: "roll",
          effects: cost,
          isCost: true
        )
      )
    }
    return pending
  }

  /// Harm to a named layer counts as what
  /// it really took, whichever layer the
  /// review's reading would land on.
  func testNamedHarm() {
    let named = hurt("Grit", 2)
    XCTAssertTrue(
      save.agrees([.hurt(2)], with: [named])
    )
    XCTAssertFalse(
      save.agrees([.hurt(1)], with: [named])
    )
    // Mail holds 3: nine at it takes 3,
    // not the nine a plain hurt would.
    let capped = hurt("Mail", 9)
    XCTAssertFalse(
      save.agrees([.hurt(9)], with: [capped])
    )
    XCTAssertTrue(
      save.agrees([.hurt(3)], with: [capped])
    )
  }

  /// Mending a whole layer does nothing,
  /// though a plain heal would mend
  /// another.
  func testNamedMending() throws {
    let worn = try save.applying(
      [hurt("Grit", 2)]
    )
    let whole = Effect.layer(
      .heal(layer: "Mail", amount: 2)
    )
    XCTAssertFalse(
      worn.agrees([.heal(2)], with: [whole])
    )
    XCTAssertTrue(
      worn.agrees([], with: [whole])
    )
  }

  /// A layer gained this turn can take
  /// the turn's harm, and one lost
  /// doesn't change what was taken.
  func testNewLayer() {
    let told = [ward, hurt("Ward", 2), gold]
    XCTAssertTrue(
      save.agrees(
        [.hurt(2), gold], with: told
      )
    )
    XCTAssertFalse(
      save.agrees(
        [.hurt(3), gold], with: told
      )
    )
    XCTAssertTrue(
      save.agrees(
        [.hurt(2)], with: [shed, .hurt(2)]
      )
    )
  }

  /// The judge's reading keeps a layer
  /// gained before the harm before it:
  /// the ward takes the two, not grit.
  func testShieldBeforeHarm() throws {
    let two = Effect.add(
      item: "gold", count: 2
    )
    let kept = try XCTUnwrap(
      TurnRunner.staging(
        [.hurt(2), two],
        of: turn([ward, .hurt(2), gold]),
        save
      )
    )
    XCTAssertEqual(
      kept.effects, [ward, .hurt(2), two]
    )
    let after = try save.applying(
      kept.effects
    )
    XCTAssertEqual(
      after.layers.map(\.now), [2, 3, 2, 5]
    )
    // A reading of other harm goes in
    // the same place.
    let more = TurnRunner.staging(
      [.hurt(3), gold],
      of: turn([ward, .hurt(2), gold]),
      save
    )
    XCTAssertEqual(
      more?.effects, [ward, .hurt(3), gold]
    )
  }

  /// And one lost before the harm is gone
  /// before it; one lost after it goes
  /// after.
  func testShedBeforeHarm() throws {
    let read = [Effect.hurt(1), gold]
    let first = try XCTUnwrap(
      TurnRunner.staging(
        read,
        of: turn([shed, .hurt(2), gold]),
        save
      )
    )
    XCTAssertEqual(
      first.effects, [shed, .hurt(1), gold]
    )
    let last = try XCTUnwrap(
      TurnRunner.staging(
        read,
        of: turn([.hurt(2), gold, shed]),
        save
      )
    )
    XCTAssertEqual(
      last.effects, [.hurt(1), gold, shed]
    )
  }

  /// Only the gold is in question: the
  /// poison stays in the grit it was
  /// aimed at, not the mail a plain hurt
  /// would land on.
  func testKeepsNamedHarm() throws {
    let poison = hurt("Grit", 2)
    let two = Effect.add(
      item: "gold", count: 2
    )
    let kept = try XCTUnwrap(
      TurnRunner.staging(
        [.hurt(2), two],
        of: turn([poison, gold]),
        save
      )
    )
    XCTAssertEqual(
      kept.effects, [poison, two]
    )
    let after = try save.applying(
      kept.effects
    )
    XCTAssertEqual(
      after.layers.map(\.now), [3, 2, 3]
    )
  }

  /// The review's reading is played round
  /// the narrator's layers as they fell:
  /// a ward raised after the blow doesn't
  /// soak it, and mail shed before it
  /// doesn't either.
  func testAgreesInOrder() {
    var thin = save
    thin.layers = [Layer("Grit", 5)]
    XCTAssertTrue(
      thin.agrees(
        [.hurt(9)], with: [.hurt(9), ward]
      )
    )
    // Raised before it, the ward takes
    // its share: five isn't the nine.
    XCTAssertTrue(
      thin.agrees(
        [.hurt(9)], with: [ward, .hurt(9)]
      )
    )
    XCTAssertFalse(
      thin.agrees(
        [.hurt(5)], with: [ward, .hurt(9)]
      )
    )
    thin.layers.insert(
      Layer("Mail", 3), at: 0
    )
    XCTAssertTrue(
      thin.agrees(
        [.hurt(9)], with: [shed, .hurt(9)]
      )
    )
    // No harm told to place the ward by:
    // either end will do, but harm the
    // narrator never told still differs.
    XCTAssertTrue(
      thin.agrees([], with: [ward])
    )
    XCTAssertFalse(
      thin.agrees([.hurt(2)], with: [ward])
    )
  }

  /// Where the order can't be told, the
  /// narrator's changes stand.
  func testUnclearOrder() {
    // The narrator did no harm to place
    // the ward by.
    XCTAssertNil(
      TurnRunner.staging(
        [.hurt(2)], of: turn([ward]), save
      )
    )
    // The ward sits between two hurts.
    XCTAssertNil(
      TurnRunner.staging(
        [.hurt(3)],
        of: turn([.hurt(1), ward, .hurt(1)]),
        save
      )
    )
    // A roll's cost does harm too.
    let costly = turn(
      [ward, .hurt(2)], cost: [.hurt(1)]
    )
    XCTAssertNil(
      TurnRunner.staging(
        [.hurt(1), .hurt(3)],
        of: costly,
        save
      )
    )
    // The same harm: the narrator's own
    // stays, cost and all.
    XCTAssertEqual(
      TurnRunner.staging(
        [.hurt(1), .hurt(2)],
        of: costly,
        save
      ),
      costly
    )
    // No harm either way: the ward stays.
    let two = Effect.add(
      item: "gold", count: 2
    )
    XCTAssertEqual(
      TurnRunner.staging(
        [two], of: turn([ward, gold]), save
      )?.effects,
      [ward, two]
    )
  }
}
