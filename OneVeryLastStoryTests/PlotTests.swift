@testable import OneVeryLastStory
import XCTest

/// What the character does about quests, and
/// what the app keeps of them.
final class PlotTests: XCTestCase {
  private let kit = QuestKit()

  private func refuses(
    _ deed: Deed,
    on save: Save,
    _ error: LedgerError
  ) {
    XCTAssertThrowsError(
      try save.applying([.quest(deed)])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError, error
      )
    }
  }

  /// Taken, learned more of, and done; what
  /// it began with is what they were told.
  func testDeeds() throws {
    let name = "The cave raid"
    let open = try kit.save()
    for deed in [
      Deed.finish(name), .drop(name),
    ] {
      refuses(deed, on: open, .missing(name))
    }
    refuses(
      .take("No"), on: open, .missing("No")
    )
    let save = try open.applying([
      .quest(.take("THE CAVE RAID")),
      .quest(.learn(name, " Two boats. ")),
      .quest(.learn(name, "Two boats.")),
      .quest(.learn(name, " ")),
    ])
    XCTAssertEqual(
      save.plot.quests[0].notes,
      ["Tam asks for help.", "Two boats."]
    )
    refuses(
      .take(name), on: save, .missing(name)
    )
    let done = try save.applying([
      .quest(.finish(name)),
    ])
    XCTAssertEqual(
      done.plot.quests[0].stage, .done
    )
    refuses(
      .learn(name, "x"),
      on: done,
      .missing(name)
    )
    let again = try save.applying([
      .quest(.drop(name)),
      .quest(.take(name)),
    ])
    XCTAssertEqual(
      again.plot.at(.active).count, 1
    )
  }

  /// Three at once at most; one that just
  /// found them begins with what they saw.
  func testMost() throws {
    var save = try kit.place.save()
    save.plot.quests = ["a", "b", "c", "d"]
      .map { QuestKit.rumor($0) }
    save.plot.quests[0].hook = ""
    save.plot.quests[0].scene = "A fight."
    save = try save.applying(
      ["a", "b", "c"].map {
        .quest(.take($0))
      }
    )
    XCTAssertEqual(
      save.plot.quests[0].notes, ["A fight."]
    )
    refuses(
      .take("d"), on: save, .tooMany("d")
    )
  }

  /// The story shows what was done, but not
  /// what was learned.
  func testReceipts() {
    let deeds: [Deed] = [
      .take("A"), .finish("A"), .drop("A"),
      .learn("A", "b"),
    ]
    XCTAssertEqual(
      deeds.map(\.receipt),
      [
        "Quest taken: A", "Quest done: A",
        "Quest let go: A", "A: b",
      ]
    )
    XCTAssertEqual(
      deeds.map { Effect.quest($0).isNote },
      [false, false, false, true]
    )
    XCTAssertFalse(
      deeds.map(Effect.quest)
        .contains(where: \.counts)
    )
  }

  /// The oldest not heard of make room for
  /// new ones; what's on stays.
  func testRoom() {
    var plot = Plot()
    plot.add(
      ["a", "b", "c", "d"].map {
        QuestKit.rumor($0)
      }
    )
    plot.quests[0].isHeard = true
    plot.add([
      QuestKit.rumor("A"),
      QuestKit.rumor("e"),
    ])
    XCTAssertEqual(
      plot.quests.map(\.name),
      ["a", "c", "d", "e"]
    )
    for slot in plot.quests.indices {
      plot.quests[slot].stage = .done
    }
    plot.add(
      (1...Plot.past).map {
        var old = QuestKit.rumor("\($0)")
        old.stage = .dropped
        return old
      }
    )
    XCTAssertEqual(
      plot.quests.count, Plot.past
    )
    XCTAssertEqual(
      plot.at(.done).count, 4
    )
  }

  /// More are made when little is going on,
  /// and seldom when enough is.
  func testDue() {
    var plot = Plot()
    XCTAssertTrue(plot.isDue(at: 0))
    plot.last = 1
    XCTAssertFalse(plot.isDue(at: 5))
    XCTAssertTrue(plot.isDue(at: 6))
    plot.add([
      QuestKit.rumor("a"),
      QuestKit.rumor("b"),
    ])
    XCTAssertFalse(plot.isDue(at: 15))
    XCTAssertTrue(plot.isDue(at: 16))
    plot.quests[1].stage = .over
    XCTAssertTrue(plot.isDue(at: 6))
    plot.quests[0].stage = .active
    XCTAssertFalse(plot.isDue(at: 6))
  }

  /// The Journal shows what was taken, by
  /// how it stands, and a time only if they
  /// know it.
  func testJournal() throws {
    var save = try kit.save()
    XCTAssertTrue(save.quests.isEmpty)
    save = try kit.save(
      taken: true, 120, 240
    )
    let now = save.upkeep.clock
    func row() -> QuestRow? {
      save.quests.first?.quests.first
    }
    XCTAssertEqual(
      row()?.time, "Starts in 2 hours"
    )
    XCTAssertEqual(row()?.giver, "Old Tam")
    save.upkeep.clock = now + 121
    XCTAssertEqual(
      row()?.time, "Time left: 2 hours"
    )
    save.plot.quests[0].span?.isKnown = false
    XCTAssertNil(row()?.time)
    save.plot.quests[0].stage = .over
    save.plot.quests[0].isNews = true
    XCTAssertEqual(
      save.quests.map(\.title), ["Quests"]
    )
    save.plot.quests[0].isNews = false
    XCTAssertEqual(
      save.quests.map(\.id), [.over]
    )
    save.plot = SeedData.plot(at: now)
    XCTAssertEqual(
      save.quests.map(\.title),
      [
        "Quests", "Quests done",
        "Quests let go", "Ended without you",
      ]
    )
  }

  /// Someone who wasn't there hears of it
  /// all anew.
  func testHeir() throws {
    var save = try kit.save(taken: true)
    save.plot.quests[0].isHeard = true
    var done = QuestKit.rumor("old")
    done.stage = .done
    save.plot.quests.append(done)
    save.plot.forget()
    let raid = save.plot.quests[0]
    XCTAssertEqual(raid.stage, .open)
    XCTAssertEqual(raid.notes, [])
    XCTAssertFalse(raid.isHeard)
    XCTAssertNil(raid.taken)
    XCTAssertEqual(
      save.plot.quests[1].stage, .done
    )
  }

  /// With a quarter of a known time left,
  /// the character is in trouble.
  func testPressed() throws {
    var save = try kit.save(taken: true)
    let now = save.upkeep.clock
    save.upkeep.clock = now + 134
    XCTAssertFalse(save.isPressed)
    save.upkeep.clock = now + 135
    XCTAssertTrue(save.isPressed)
    XCTAssertEqual(save.trouble, .late)
    save.plot.quests[0].span?.isKnown = false
    XCTAssertFalse(save.isPressed)
  }

  /// Saved and read back; an older save has
  /// none.
  func testSaved() throws {
    let save = try kit.save(taken: true)
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder()
        .decode(Save.self, from: data)
        .plot,
      save.plot
    )
  }
}
