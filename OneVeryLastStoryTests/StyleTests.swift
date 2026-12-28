@testable import OneVeryLastStory
import XCTest

/// How an adventure is told, the steps of
/// writing one, the ideas offered, and
/// jumping about the story.
@MainActor
final class StyleTests: XCTestCase {
  /// Every choice has a name of its own
  /// and something to tell the narrator.
  func testChoices() {
    let titles = Style.Tone.allCases
      .map(\.title)
      + Style.Will.allCases.map(\.title)
      + Style.Length.allCases.map(\.title)
    XCTAssertEqual(Set(titles).count, 10)
    let briefs = Style.Tone.allCases
      .map(\.brief)
      + Style.Will.allCases.map(\.brief)
      + Style.Length.allCases.map(\.brief)
    XCTAssertEqual(Set(briefs).count, 10)
    XCTAssertEqual(
      Style.Tone.dark.id, .dark
    )
    XCTAssertEqual(Style.Will.easy.id, .easy)
    XCTAssertEqual(
      Style.Length.rich.id, .rich
    )
  }

  /// The narrator and the writer are told
  /// the style, or that it's theirs.
  func testManner() throws {
    XCTAssertEqual(
      ChatGPT.manner(nil),
      "How to tell it: as you see fit."
    )
    let style = Style(
      tone: .dark,
      will: .stubborn,
      length: .brief
    )
    let told = ChatGPT.manner(style)
    for part in [
      "tone dark (grim", "stubborn (they",
      "brief (two to four sentences)",
    ] {
      XCTAssertTrue(
        told.contains(part), part
      )
    }
    var save = Save.start()
    save.style = style
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: Pending(
          id: "t", start: 0, message: "Go"
        ),
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertTrue(prompt.contains(told))
    let request = try ChatGPT.writing(
      "Bees",
      model: "m",
      token: "t",
      style: style
    )
    let body = String(
      data: request.httpBody ?? Data(),
      encoding: .utf8
    )
    XCTAssertEqual(
      body?.contains("tone dark (grim"),
      true
    )
  }

  /// Restyling counts from the next turn,
  /// and waits for a turn being played.
  func testRestyle() {
    let game = Campaign.sample(at: .now)
    XCTAssertNil(game.save?.style)
    let dark = Style(tone: .dark)
    game.restyle(dark)
    XCTAssertEqual(game.save?.style, dark)
    var save = Save.start()
    save.pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    game.keep(save)
    game.restyle(dark)
    XCTAssertNil(game.save?.style)
  }

  /// Each step is done, being done or
  /// still to do.
  func testWritingSteps() {
    let steps = WritingStep.allCases
    XCTAssertEqual(
      steps.map { $0.symbol(at: .writing) },
      [
        "checkmark.circle.fill",
        "pencil.circle", "circle",
      ]
    )
    XCTAssertEqual(
      Set(steps.map(\.title)).count, 3
    )
    XCTAssertEqual(
      steps.map(\.id), [0, 1, 2]
    )
  }

  /// The empty box shows one of the ideas.
  func testIdeas() {
    let all = Ideas.all
    XCTAssertEqual(Set(all).count, all.count)
    XCTAssertEqual(Ideas.pick(0), all[0])
    XCTAssertEqual(
      Ideas.pick(all.count + 1), all[1]
    )
    XCTAssertTrue(
      all.contains(Ideas.pick(nil))
    )
  }

  /// Up goes to what the player wrote
  /// before the line last jumped to.
  func testJumps() {
    let kinds: [Line.Kind] = [
      .narration, .player, .detail,
      .narration, .player, .narration,
    ]
    let lines = kinds.enumerated().map {
      Line(id: $0, text: "", kind: $1)
    }
    XCTAssertEqual(
      lines.turn(before: nil), 4
    )
    XCTAssertEqual(lines.turn(before: 4), 1)
    XCTAssertNil(lines.turn(before: 1))
    // Up from the first message, or with
    // none, goes to the story's first
    // line, and stays there.
    XCTAssertEqual(lines.above(nil), 4)
    XCTAssertEqual(lines.above(1), 0)
    XCTAssertEqual(lines.above(0), 0)
    // Down goes to the last suggestion,
    // or the latest line with none.
    XCTAssertEqual(
      lines.bottom("Wait"), .idea("Wait")
    )
    XCTAssertEqual(
      lines.bottom(nil), .line(5)
    )
  }

  /// A journal entry says what they are
  /// to the character; a later note keeps
  /// it unless it gives another.
  func testBonds() {
    let met = ToolFigure(
      Figure(
        name: "Ana",
        kind: .person,
        note: "A smith.",
        bond: "  rival  "
      )
    )
    .figure
    var journal = [Figure]().noting([met])
    XCTAssertEqual(journal[0].bond, "rival")
    journal = journal.noting([
      Figure(
        name: "ana",
        kind: .person,
        note: ""
      ),
    ])
    XCTAssertEqual(journal[0].bond, "rival")
    journal = journal.noting([
      Figure(
        name: "Ana",
        kind: .person,
        note: "",
        bond: "friend"
      ),
      Figure(
        name: "Bo",
        kind: .animal,
        note: "A dog.",
        bond: " "
      ),
    ])
    XCTAssertEqual(
      journal.map(\.bond), ["friend", nil]
    )
    XCTAssertEqual(
      ChatGPT.journal(journal),
      "Ana (person, friend): A smith.; "
        + "Bo (animal): A dog."
    )
  }
}
