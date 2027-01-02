@testable import OneVeryLastStory
import XCTest

/// How rolls and harm are drawn in the
/// story, and how full a layer's or a pool's
/// bar is.
@MainActor
final class CardTests: XCTestCase {
  private func roll(_ result: Int) -> Roll {
    Roll(
      action: "leap",
      label: "Leap",
      target: 12,
      result: result,
      who: "Mira",
      strength: "Nimble",
      bonus: 4
    )
  }

  func testRoll() {
    XCTAssertEqual(
      roll(9).card,
      Card(
        die: "9",
        title: "Mira · Leap",
        detail: """
          Rolled 9 + 4 (Nimble) = 13, \
          needed 12
          """,
        verdict: "Success",
        tone: .good
      )
    )
    let missed = roll(2).card
    XCTAssertEqual(missed.verdict, "Failure")
    XCTAssertEqual(missed.tone, .bad)
    XCTAssertEqual(
      RollRow(turn: 3, roll: roll(9)).card
        .title,
      "Turn 3: Mira · Leap"
    )
  }

  /// A search is good news if it found
  /// something, and bad if it set off a
  /// trap.
  func testSearch() {
    var look = roll(9)
    let key = Stack(item: "key", count: 1)
    let ends: [(Sweep, Card.Tone)] = [
      (
        Sweep(
          who: "Desk",
          found: [key],
          isOpen: true
        ),
        .good
      ),
      (
        Sweep(
          who: "Desk",
          found: [],
          isOpen: true
        ),
        .plain
      ),
      (
        Sweep(
          who: "Desk",
          found: [],
          isOpen: true,
          sprung: "needle"
        ),
        .bad
      ),
    ]
    for (sweep, tone) in ends {
      look.search = sweep
      XCTAssertEqual(look.card.tone, tone)
      XCTAssertNil(look.card.verdict)
      XCTAssertEqual(
        look.card.detail, look.noted(sweep)
      )
    }
  }

  /// Harm is bad news for the character
  /// alone, when any got through.
  func testHit() {
    var hit = Hit(
      what: "an arrow",
      dice: [6],
      layer: "Mail",
      defense: 2
    )
    XCTAssertEqual(
      hit.card,
      Card(
        title: "An arrow",
        detail: "Harm 6 − 2 (Mail) = 4",
        tone: .bad
      )
    )
    hit.who = "Guard"
    XCTAssertEqual(hit.card.tone, .plain)
    let held = Hit(
      what: "an arrow",
      layer: "Mail",
      stopped: true
    )
    XCTAssertEqual(
      held.card.symbol, "shield.fill"
    )
    XCTAssertEqual(held.card.tone, .plain)
    XCTAssertEqual(
      Hit(what: "the drop").card.tone, .bad
    )
  }

  /// A card rolls in once, and only if it
  /// came with a turn since the app opened.
  func testFresh() {
    let cards = FreshCards()
    XCTAssertFalse(cards.isFresh(9))
    let save = Save.start()
    cards.begin(save)
    let next = save.story.count
    XCTAssertFalse(cards.isFresh(next - 1))
    XCTAssertTrue(cards.isFresh(next))
    cards.show(next)
    XCTAssertFalse(cards.isFresh(next))
    cards.begin(nil)
    XCTAssertTrue(cards.isFresh(next + 1))
  }

  func testMeter() {
    var mail = Layer("Mail", 6)
    XCTAssertEqual(mail.meter.share, 1)
    XCTAssertFalse(mail.meter.isLow)
    mail.now = 2
    XCTAssertTrue(mail.meter.isLow)
    XCTAssertEqual(
      mail.meter.label, "2 of 6"
    )
    let dry = Pool(
      name: "Mana", now: 0, full: 0
    )
    XCTAssertEqual(dry.meter.share, 0)
    XCTAssertEqual(dry.meter.name, "Mana")
  }
}
