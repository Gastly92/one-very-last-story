@testable import OneVeryLastStory
import XCTest

/// Searches of someone new, asked for twice,
/// or corrected after.
@MainActor
final class SearchEdgeTests: XCTestCase {
  private let kit = SearchKit()

  private func campaign() -> Campaign {
    kit.fight.harm.campaign(kit.save)
  }

  /// Someone nobody spoke of comes in, and
  /// gets a sheet before they're searched.
  /// The Keeper isn't told why, and the app
  /// draws who has the one key. An answer
  /// that couldn't be used is noted.
  func testMakesFirst() async throws {
    var made = SearchKit.guardsman("Porters")
    var one = SearchKit.key
    one.holder = 0
    made.secrets = [one]
    let table = FightTable(
      sheets: [[], [made]]
    )
    let porter = Newcomer(
      name: "Porters",
      count: 3,
      note: "Tired"
    )
    let save = try await kit.play(
      [
        .stage(
          action: "in",
          effects: [.enter(porter)]
        ),
        kit.frisk("porters", members: 9),
      ],
      in: campaign(),
      table,
      [12]
    )
    let porters = save.others[2]
    XCTAssertEqual(
      [porters.count, porters.searched],
      [3, 3]
    )
    XCTAssertEqual(porters.note, porter.note)
    XCTAssertEqual(
      porters.items.map(\.item),
      ["halberd", "brass key"]
    )
    let castings = await table.castings
    XCTAssertEqual(
      castings.map(\.people.count), [1, 1]
    )
    XCTAssertFalse(
      ChatGPT.wanted(castings[0])
        .contains("search them")
    )
    XCTAssertEqual(
      save.log[0].mark?.notes,
      [
        "the Keeper's sheets: no sheet for "
          + "Porters",
      ]
    )
  }

  /// If the Keeper can't be reached the turn
  /// is kept, and a story changed meanwhile
  /// makes it stale.
  func testNoSheet() async throws {
    let game = campaign()
    do {
      _ = try await kit.play(
        [kit.frisk("Cook")],
        in: game,
        FightTable(sheets: [nil]),
        []
      )
      XCTFail("No answer came")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    XCTAssertEqual(
      game.save?.pending?.rolls, []
    )
    let gate = Gate()
    let other = campaign()
    let turn = Task {
      try await kit.play(
        [kit.frisk("Cook")],
        in: other,
        SlowKeeper(gate: gate),
        []
      )
    }
    await gate.reached()
    other.keep(kit.save)
    await gate.open()
    let result = await turn.result
    XCTAssertThrowsError(try result.get()) {
      XCTAssertEqual(
        $0 as? TurnError, .stale
      )
    }
  }

  /// The same search again changes nothing,
  /// another of the same person by the same
  /// hands is refused, and by other hands
  /// it's rolled. What was found can't be
  /// had while it's still on them.
  func testRefusals() async throws {
    let save = try await kit.play(
      [
        kit.frisk("Stair guard"),
        kit.frisk("Stair guard"),
        kit.frisk("Stair guard", "again"),
        kit.frisk(
          "Stair guard", "bram", by: "bram"
        ),
        .stage(
          action: "take",
          effects: [kit.taking[1]]
        ),
        .stage(
          action: "give",
          effects: [
            .ally(
              "Bram",
              .add(
                item: "Brass key", count: 1
              )
            ),
          ]
        ),
      ],
      in: campaign(),
      FightTable(),
      [3, 15]
    )
    XCTAssertEqual(
      save.log[0].rolls.map(\.who),
      [nil, "Bram"]
    )
    let notes = save.log[0].mark?.notes ?? []
    XCTAssertEqual(notes.count, 3)
    XCTAssertTrue(
      notes[0].contains("was searched")
    )
    XCTAssertTrue(
      notes[1].contains(
        "brass key is still on"
      )
    )
    XCTAssertEqual(
      save.count(of: "brass key"), 0
    )
  }

  /// A correction can't have it for nothing
  /// either; one that takes it works, and
  /// what the search found stands.
  func testCorrection() async throws {
    for (effects, kept) in [
      ([kit.taking[1]], 0),
      (kit.taking, 1),
    ] {
      let read = Review.changes(
        [kit.taking[1]], evidence: "Taken"
      )
      let save = try await kit.play(
        [kit.frisk("Stair guard")],
        in: campaign(),
        ScriptReviewer([read, read]),
        [15],
        fixes: [
          Correction(
            effects: effects,
            text: ["Yours."]
          ),
        ]
      )
      XCTAssertEqual(
        save.count(of: "brass key"), kept
      )
      XCTAssertEqual(
        save.others[1].secrets, []
      )
    }
  }
}
