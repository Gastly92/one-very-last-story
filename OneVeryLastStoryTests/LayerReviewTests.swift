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
  }

  /// And one lost before the harm is gone
  /// before it; one lost after it goes
  /// after.
  func testShedBeforeHarm() throws {
    let two = Effect.add(
      item: "gold", count: 2
    )
    let read = [Effect.hurt(2), two]
    let first = try XCTUnwrap(
      TurnRunner.staging(
        read,
        of: turn([shed, .hurt(2), gold]),
        save
      )
    )
    XCTAssertEqual(
      first.effects, [shed, .hurt(2), two]
    )
    let last = try XCTUnwrap(
      TurnRunner.staging(
        read,
        of: turn([.hurt(2), gold, shed]),
        save
      )
    )
    XCTAssertEqual(
      last.effects, [.hurt(2), two, shed]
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
    XCTAssertNil(
      TurnRunner.staging(
        [.hurt(1), .hurt(2)],
        of: turn(
          [ward, .hurt(2)], cost: [.hurt(1)]
        ),
        save
      )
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
