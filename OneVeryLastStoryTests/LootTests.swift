@testable import OneVeryLastStory
import XCTest

/// A thing a search found is had only by
/// taking it from whoever it was found on,
/// and only as many as were taken.
@MainActor
final class LootTests: XCTestCase {
  private let kit = SearchKit()
  private let owner = "Stair guard"

  /// `count` gained (or, below 0, given up)
  /// by `who`: the character with no name.
  private func trade(
    _ count: Int,
    _ who: String? = nil
  ) -> Effect {
    let item = "brass key"
    let own: Effect = count > 0
      ? .add(item: item, count: count)
      : .use(item: item, count: -count)
    guard let who, let theirs = Trade(own)
    else { return own }
    return .ally(who, theirs)
  }

  private func gain(
    _ who: String,
    _ count: Int,
    isGain: Bool = true
  ) -> Trading? {
    Trading(
      who, "Brass key", count, isGain: isGain
    )
  }

  /// Whether a turn that found the key may
  /// have `effects`, a change each.
  private func allows(
    _ effects: [Effect],
    prior: [Trading]? = nil,
    also other: Sweep? = nil
  ) -> Bool {
    var turn = Pending(
      id: "t", start: 0, message: "Go"
    )
    turn.rolls = [
      Roll(
        action: "frisk",
        label: "Look",
        target: 0,
        result: 20,
        search: Sweep(
          who: owner,
          found: [SearchKit.key.stack],
          prior: prior
        )
      ),
    ]
    if let other {
      turn.rolls.append(
        Roll(
          action: "frisk",
          label: "Look",
          target: 0,
          result: 20,
          search: other
        )
      )
    }
    turn.stages = effects.map {
      Stage(action: "a", effects: [$0])
    }
    let fits = try? turn.check(on: .start())
    return fits != nil
  }

  /// As many as were taken, by whoever takes
  /// them, and passed on from there.
  func testTaken() {
    let fine: [[Effect]] = [
      [],
      [trade(-1, owner)],
      [trade(-1, "stair GUARD"), trade(1)],
      [trade(1), trade(-1, owner)],
      [trade(-1, owner), trade(1, "Bram")],
      [
        trade(-1, owner), trade(1),
        trade(-1), trade(1, "Bram"),
      ],
      [
        .ally(owner, .heal(1)),
        .add(item: "rope", count: 9),
      ],
      [trade(1, owner)],
    ]
    for effects in fine {
      XCTAssertTrue(allows(effects))
    }
  }

  /// Not from someone else's like it, not
  /// more than were taken, and not again
  /// after using it up.
  func testNotTaken() {
    let bad: [[Effect]] = [
      [trade(1)],
      [trade(-1, "Bram"), trade(1)],
      [trade(-1, owner), trade(99)],
      [
        trade(-1, owner), trade(.max),
        trade(.max),
      ],
      [
        trade(-1, owner), trade(1), trade(1),
      ],
      [
        trade(-1, owner), trade(1),
        trade(1, "Bram"),
      ],
      [
        trade(-1, owner), trade(1),
        trade(-1), trade(1),
      ],
    ]
    for effects in bad {
      XCTAssertFalse(allows(effects))
    }
  }

  /// What came from elsewhere before the
  /// search is no part of it.
  func testPrior() async throws {
    let prior = [gain("", 2)]
      .compactMap(\.self)
    XCTAssertTrue(
      allows([trade(2)], prior: prior)
    )
    XCTAssertFalse(
      allows([trade(3)], prior: prior)
    )
    let save = try await kit.play(
      [
        .stage(
          action: "desk", effects: [trade(2)]
        ),
        kit.frisk(owner),
        .stage(
          action: "take", effects: kit.taking
        ),
      ],
      in: kit.fight.harm.campaign(kit.save),
      ScriptReviewer(
        [.changes([trade(3)], evidence: "")]
      ),
      [15]
    )
    XCTAssertEqual(
      save.count(of: "brass key"), 3
    )
    XCTAssertEqual(
      save.log[0].rolls[0].search?.prior,
      prior
    )
  }

  /// What was handed over before the search
  /// doesn't count as taken again.
  func testBefore() {
    let prior = [
      gain(owner, 1, isGain: false),
      gain("", 1),
    ]
    .compactMap(\.self)
    let given = [trade(-1, owner), trade(1)]
    XCTAssertTrue(
      allows(given, prior: prior)
    )
    XCTAssertFalse(
      allows(
        given + [trade(1)], prior: prior
      )
    )
    XCTAssertTrue(
      allows(given + given, prior: prior)
    )
  }

  /// Two people found with the same thing:
  /// what came of the first is no part of
  /// what's taken from the second.
  func testTwoOwners() {
    let prior = [
      gain(owner, 1, isGain: false),
      gain("", 1),
    ]
    .compactMap(\.self)
    let gate = Sweep(
      who: "Gate guard",
      found: [SearchKit.key.stack],
      prior: prior
    )
    let first = [trade(-1, owner), trade(1)]
    XCTAssertTrue(allows(first, also: gate))
    XCTAssertFalse(
      allows(first + [trade(1)], also: gate)
    )
    // The first one's key can still be
    // passed on.
    XCTAssertTrue(
      allows(
        first + [
          trade(-1), trade(1, "Bram"),
        ],
        also: gate
      )
    )
    XCTAssertTrue(
      allows(
        first + [
          trade(-1, "Gate guard"), trade(1),
        ],
        also: gate
      )
    )
  }

  /// A roll can't cost a gain of it, and the
  /// judge can't rule that it's had while
  /// it's still on them.
  func testEveryWay() async throws {
    let read = Review.changes(
      [trade(1)], evidence: "You have it"
    )
    let save = try await kit.play(
      [
        kit.frisk(owner),
        .roll(
          Request(
            action: "run",
            label: "Run",
            target: 5,
            cost: [trade(1)]
          )
        ),
      ],
      in: kit.fight.harm.campaign(kit.save),
      ScriptReviewer(
        [read, read], rulings: [.review]
      ),
      [15]
    )
    XCTAssertEqual(
      save.log[0].rolls.count, 1
    )
    XCTAssertEqual(
      save.log[0].mark?.outcome, .fallback
    )
    XCTAssertEqual(
      save.count(of: "brass key"), 0
    )
    XCTAssertEqual(
      save.others[1].items.last,
      SearchKit.key.stack
    )
  }
}
