@testable import OneVeryLastStory
import XCTest

/// Reads from a script, `nil` for a reading
/// that can't be used, as none of its
/// rulings can.
private actor BlindTable: Reviewer {
  private var reads: [Review?]

  init(_ reads: [Review?]) {
    self.reads = reads
  }

  func review(
    _: ReviewRequest
  ) throws -> Review {
    guard !reads.isEmpty,
      let read = reads.removeFirst()
    else {
      throw Refused(
        note: "blank",
        cause: ReviewError.noCall
      )
    }
    return read
  }

  func judge(_: Dispute) throws -> Ruling {
    throw ReviewError.noCall
  }
}

/// A return needs a reading, and gives back
/// what was theirs, with the mark.
@MainActor
final class WitnessTests: XCTestCase {
  private let kit = LivesKit()

  private func seeking(
    _ start: Save? = nil
  ) throws -> Save {
    var save = kit.mourning(kit.way, start)
    _ = try save.take(.seek("Bram"))
    return save
  }

  /// No one comes back while the Keeper's
  /// reading, or the judge's ruling on
  /// another reading, can't be used: the
  /// turn is kept, and tried again.
  func testNeedsAReading() async throws {
    let none = Review.changes(
      [], evidence: ""
    )
    let tries: [[Review?]] = [
      [], [none], [none, none],
    ]
    for reads in tries {
      let game = kit.fight.harm
        .campaign(try seeking())
      do {
        _ = try await kit.fight.runner(
          [kit.revive(), kit.tell("Up.")],
          BlindTable(reads),
          FakeDie([])
        )
        .play("On", in: game)
        XCTFail("Settled")
      } catch {
        XCTAssertEqual(
          error as? ReviewError, .noCall
        )
      }
      let held = try XCTUnwrap(game.save)
      XCTAssertEqual(held.title, "Bram")
      XCTAssertNotNil(held.pending?.draft)
      XCTAssertNotNil(held.quest)
      XCTAssertEqual(held.items[0].count, 3)
      try await kit.fight.runner(
        [],
        LivesTable([kit.risen()]),
        FakeDie([])
      )
      .resume(game)
      let save = try XCTUnwrap(game.save)
      XCTAssertEqual(save.title, "Mara")
      XCTAssertEqual(
        save.party[0].items[0].count, 1
      )
    }
  }

  /// `save` after Mara is brought back.
  private func returned(
    _ save: Save
  ) throws -> Save {
    var next = try save.applying(
      [.soul(.back("Mara"))]
    )
    next.reckon(
      Ending(
        text: [], suggestions: [], scene: 0
      ),
      after: Pending(
        id: "a", start: 0, message: ""
      )
    )
    return next
  }

  /// What others became to whoever looked
  /// for the way isn't theirs.
  func testOwnBonds() throws {
    var start = kit.save
    start.journal.append(
      Figure(
        name: "Guard",
        kind: .person,
        note: ""
      )
    )
    var save = try seeking(start)
    save.journal = save.journal.noting(
      ["Guard", "Ferryman"].map {
        Figure(
          name: $0,
          kind: .person,
          note: "",
          bond: "friend"
        )
      }
    )
    XCTAssertEqual(
      save.journal.compactMap(\.bond).count,
      2
    )
    let back = try returned(save)
    let bonds = back.journal
      .filter { $0.bond != nil }
      .map(\.name)
    XCTAssertEqual(bonds, ["Bram"])
  }

  /// The mark takes no skill's place, and
  /// has one even with no room to learn.
  func testMarkStays() throws {
    var start = kit.save
    let spell = Trait(
      name: "cold hands",
      kind: .ability,
      note: "Freezes.",
      bonus: 2
    )
    start.traits.append(spell)
    start.traits += (2..<Trait.most).map {
      Trait(
        name: "S\($0)",
        kind: .skill,
        note: ""
      )
    }
    let back = try returned(
      try seeking(start)
    )
    XCTAssertEqual(back.traits[1], spell)
    XCTAssertEqual(
      back.traits.count, Trait.most + 1
    )
    XCTAssertEqual(
      back.traits.last?.name, "Cold hands 2"
    )
    let long = String(
      repeating: "a", count: Trait.nameLength
    )
    let full = [
      Trait(
        name: long, kind: .skill, note: ""
      ),
    ]
    XCTAssertEqual(
      full.free(long).count,
      Trait.nameLength - 4
    )
  }
}
