@testable import OneVeryLastStory
import XCTest

/// A turn the narrator's correction didn't
/// settle goes to the judge, so it never
/// waits on the player: which reading it
/// keeps, and when the narrator's stands
/// anyway.
@MainActor
final class JudgeTests: XCTestCase {
  private let bell = "bell"
  private let save = Save.start()

  /// A shot costing an arrow, then a bell
  /// taken up and held.
  private var shot: Pending {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(
        action: "shoot",
        effects: [ShootNarrator.arrow],
        isCost: true
      ),
      Stage(
        action: "take",
        effects: [.add(item: bell, count: 1)]
      ),
      Stage(
        action: "hold",
        effects: [
          .move(
            item: bell, place: "in hand"
          ),
        ]
      ),
    ]
    return pending
  }

  /// What a dispute about `shot` shows.
  private var dispute: Dispute {
    Dispute(
      turn: ReviewRequest(
        message: "Go",
        layers: [Layer("Grit", 10)],
        items: save.items,
        rolls: [],
        text: ["You ring the bell."],
        answers: ["The left"]
      ),
      told: shot.effects,
      read: [.hurt(1)],
      evidence: "It stings."
    )
  }

  /// The sample's reviewer keeps the
  /// narrator's changes.
  func testSampleKeepsTheStory() {
    XCTAssertEqual(
      SampleReviewer().judge(dispute),
      .narrator
    )
  }

  /// The review's reading replaces the
  /// narrator's changes, its costs kept,
  /// and the narrator's moves follow it
  /// where the ledger takes them.
  func testStagingTheReview() {
    var stocked = save
    stocked.items.append(
      Stack(item: "arrow", count: 1)
    )
    let arrow = ShootNarrator.arrow
    let take = Effect.add(
      item: bell, count: 1
    )
    let kept = TurnRunner.staging(
      [arrow, take], of: shot, stocked
    )
    XCTAssertEqual(
      kept?.effects, shot.effects
    )
    // No bell: holding it is dropped.
    let none = TurnRunner.staging(
      [arrow], of: shot, stocked
    )
    XCTAssertEqual(none?.effects, [arrow])
  }

  /// A move the check sends along with a
  /// valid correction is ignored: only the
  /// narrator places things.
  func testCheckDoesntPlace() {
    var stocked = save
    stocked.items.append(
      Stack(item: "arrow", count: 1)
    )
    let arrow = ShootNarrator.arrow
    let take = Effect.add(
      item: bell, count: 1
    )
    let draw = Effect.move(
      item: Gear.dagger.rawValue,
      place: "in hand"
    )
    let kept = TurnRunner.staging(
      [arrow, take, .hurt(1), draw],
      of: shot,
      stocked
    )
    XCTAssertEqual(
      kept?.effects,
      [
        arrow, take, .hurt(1),
        .move(item: bell, place: "in hand"),
      ]
    )
  }

  /// At 9 of 10 HP, a heal of 4 then a
  /// roll's cost of 2 ends at 8; staged
  /// after the cost, the heal would end at
  /// 10, which isn't the check's reading,
  /// so the narrator's changes stand.
  func testCappedHealBeforeCost() {
    var hurt = save
    hurt.layers[0].now = 9
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(
        action: "climb",
        effects: [.hurt(2)],
        isCost: true
      ),
    ]
    XCTAssertNil(
      TurnRunner.staging(
        [.heal(4), .hurt(2)],
        of: pending,
        hurt
      )
    )
  }

  /// The narrator's changes stand when the
  /// review's reading lacks a roll's cost,
  /// can't be placed around the costs, or
  /// the ledger refuses it.
  func testUnusableReadings() {
    var stocked = save
    stocked.items.append(
      Stack(item: "arrow", count: 1)
    )
    let arrow = ShootNarrator.arrow
    XCTAssertNil(
      TurnRunner.staging(
        [.hurt(1)], of: shot, stocked
      )
    )
    let rope = Effect.use(
      item: "rope", count: 1
    )
    XCTAssertNil(
      TurnRunner.staging(
        [arrow, rope], of: shot, stocked
      )
    )
    var split = shot
    split.stages.insert(
      Stage(
        action: "rest", effects: [.heal(1)]
      ),
      at: 0
    )
    XCTAssertNil(
      TurnRunner.staging(
        [arrow, .heal(2)], of: split, stocked
      )
    )
  }
}
