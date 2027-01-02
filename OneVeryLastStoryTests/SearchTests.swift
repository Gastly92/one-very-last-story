@testable import OneVeryLastStory
import XCTest

/// Going through what someone has on them:
/// the app looks, rolls, and says only what
/// was found.
@MainActor
final class SearchTests: XCTestCase {
  private let kit = SearchKit()

  private func campaign(
    _ save: Save? = nil
  ) -> Campaign {
    kit.fight.harm.campaign(
      save ?? kit.save
    )
  }

  /// What the narrator is sent of `save`,
  /// and its story and dice.
  private func known(
    _ save: Save
  ) -> String {
    let context = TurnContext(
      save: save,
      pending: Pending(
        id: "t",
        start: save.revision,
        message: "Go"
      ),
      staged: save,
      telling: Telling()
    )
    let shown = save.story.map(\.text)
      + save.rolls.compactMap(\.card.detail)
      + save.log.flatMap(\.effects)
        .map(\.receipt)
      + save.journal.map(\.note)
    return shown.joined(separator: "\n")
      + ChatGPT.prompt(context)
  }

  /// The story after going through the
  /// guard with nothing to hide.
  private func searched()
    async throws -> Save {
    try await kit.play(
      [kit.frisk("door guard")],
      in: campaign(),
      ScriptReviewer(
        [.changes([], evidence: "")]
      ),
      [20]
    )
  }

  /// The plan's test: two guards, and the
  /// first searched has nothing. Saved and
  /// opened again, the key is where it was
  /// made, and nobody knows of it until the
  /// second is searched. Then it's taken,
  /// once.
  func testTwoGuards() async throws {
    let first = try await searched()
    XCTAssertEqual(
      first.log[0].rolls[0].summary,
      "Go through the coat: rolled 20: "
        + "nothing found"
    )
    let reopened = try JSONDecoder().decode(
      Save.self,
      from: try JSONEncoder().encode(first)
    )
    XCTAssertEqual(
      reopened.others[1].secrets,
      [SearchKit.key]
    )
    XCTAssertFalse(
      known(reopened).names("brass key")
    )
    try await take(from: reopened)
  }

  /// Searches the second guard and takes the
  /// key.
  private func take(
    from save: Save
  ) async throws {
    let second = try await kit.play(
      [
        kit.frisk("Stair guard"),
        .stage(
          action: "take", effects: kit.taking
        ),
      ],
      in: campaign(save),
      ScriptReviewer(
        [
          .changes(
            [kit.taking[1]], evidence: ""
          ),
        ]
      ),
      [10]
    )
    XCTAssertEqual(
      second.log[1].rolls[0].summary,
      "Go through the coat: rolled 10: "
        + "found brass key"
    )
    XCTAssertEqual(
      second.rolls[0].card.detail,
      "Rolled 10: found brass key"
    )
    XCTAssertEqual(
      second.log[1].mark?.outcome, .agreed
    )
    XCTAssertEqual(
      second.count(of: "brass key"), 1
    )
    XCTAssertEqual(
      second.others[1].items.map(\.item),
      ["halberd"]
    )
    XCTAssertEqual(
      second.others[1].secrets, []
    )
    XCTAssertThrowsError(
      try second.applying(kit.taking)
    )
  }

  /// A poor roll and someone with nothing to
  /// hide read the same.
  func testNothing() async throws {
    var lines: [String] = []
    for guardsman in kit.save.others {
      let who = guardsman.name
      let save = try await kit.play(
        [kit.frisk(who)],
        in: campaign(),
        FightTable(),
        [9]
      )
      lines.append(
        save.log[0].rolls[0].summary
          + (save.rolls[0].card.detail ?? "")
      )
      XCTAssertFalse(
        known(save).names("brass key")
      )
    }
    XCTAssertEqual(lines[0], lines[1])
    XCTAssertEqual(
      lines[0],
      "Go through the coat: rolled 9: "
        + "nothing found"
        + "Rolled 9: nothing found"
    )
  }

  /// Caught at it, they find nothing; done
  /// unnoticed, what turned up is told.
  func testUnnoticed() async throws {
    let ends = [
      11: "needed 12: failure",
      12: "needed 12: unnoticed, found "
        + "brass key",
    ]
    for (die, end) in ends {
      let save = try await kit.play(
        [
          kit.frisk(
            "Stair guard", target: 12
          ),
        ],
        in: campaign(),
        FightTable(),
        [die]
      )
      let roll = save.log[0].rolls[0]
      XCTAssertEqual(roll.worked, die > 11)
      XCTAssertTrue(
        roll.summary.hasSuffix(
          ": rolled \(die), \(end)"
        )
      )
      XCTAssertEqual(
        save.rolls[0].card.detail,
        "Rolled \(die), " + end
          .replacing(": failure", with: "")
      )
    }
    let empty = try await kit.play(
      [kit.frisk("Door guard", target: 2)],
      in: campaign(),
      FightTable(),
      [12]
    )
    let line = empty.log[0].rolls[0].summary
    XCTAssertEqual(
      empty.rolls[0].card.detail,
      "Rolled 12, needed 2: unnoticed, "
        + "nothing found"
    )
    XCTAssertTrue(
      line.hasSuffix(
        ": unnoticed, nothing found"
      )
    )
  }

  /// In a crowd one has the key: whoever is
  /// searched next may not be the one, and
  /// several at once are more likely to be.
  func testCrowd() async throws {
    var crowd = SearchKit.guardsman("Guards")
    var one = SearchKit.key
    one.holder = 2
    crowd.secrets = [one]
    crowd.count = 4
    var start = kit.save
    start.others = [crowd]
    let game = campaign(start)
    let save = try await kit.play(
      [
        kit.frisk("Guards", "a"),
        kit.frisk("Guards", "b"),
        kit.frisk("Guards", "c"),
      ],
      in: game,
      FightTable(),
      [20, 20, 20]
    )
    XCTAssertEqual(
      save.log[0].rolls.map(\.worked),
      [false, false, true]
    )
    XCTAssertEqual(
      save.others[0].searched, 3
    )
    crowd.searched = 3
    let more = [2, 3, 4].map {
      crowd.hidden(within: 20, of: $0).count
    }
    XCTAssertEqual(more, [0, 0, 1])
  }
}
