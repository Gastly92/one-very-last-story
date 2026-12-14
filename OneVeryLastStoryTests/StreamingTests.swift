@testable import OneVeryLastStory
import XCTest

/// Turns a model narrates: its words show
/// as they come and are saved with each
/// step; its tool calls are the steps.
@MainActor
final class StreamingTests: XCTestCase {
  private let kit = TurnKit()

  /// Words before a roll are saved with it,
  /// and the turn's text is all it wrote.
  func testWordsSavedWithTheirStep()
    async throws {
    let game = kit.campaign()
    let die = FakeDie([3])
    try await kit.runner(
      [
        .text("You loose"),
        .text(" the arrow."),
        .call(kit.shot),
        .text("\n\nIt flies wide."),
        .call(.finish(kit.done)),
      ],
      die: die
    )
    .play("Shoot", in: game)
    let save = try XCTUnwrap(game.save)
    let entry = try XCTUnwrap(save.log.last)
    XCTAssertEqual(
      entry.text,
      [
        "You loose the arrow.",
        "It flies wide.",
      ]
    )
    XCTAssertEqual(
      entry.rolls.map(\.result), [3]
    )
    let shot = try roll(save)
    XCTAssertEqual(
      try told(save, after: "Shoot"),
      [
        "You loose the arrow.",
        shot,
        "It flies wide.",
      ]
    )
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(save.suggestions, ["Go"])
  }

  /// The screen shows words as they come,
  /// before they're saved.
  func testWordsShowAsTheyCome()
    async throws {
    let game = kit.campaign()
    let gate = Gate()
    let telling = Telling()
    let runner = kit.runner(
      [
        .text("Half"),
        .text(" told"),
        .hold(gate),
        .call(.finish(kit.done)),
      ],
      telling: telling
    )
    let turn = Task {
      try await runner.play(
        "Wait", in: game
      )
    }
    await gate.reached()
    XCTAssertEqual(
      telling.words, "Half told"
    )
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(save.pending?.told, [])
    XCTAssertEqual(
      save.story(writing: telling.words)
        .last?.text,
      "Half told"
    )
    await gate.open()
    try await turn.value
    XCTAssertEqual(telling.words, "")
    XCTAssertEqual(
      game.save?.log.last?.text,
      ["Half told"]
    )
  }

  /// Words never saved with a step are
  /// dropped when the answer fails.
  func testUnsavedWordsDropped() async {
    let game = kit.campaign()
    let telling = Telling()
    do {
      try await kit.runner(
        [.text("Lost words"), .fail],
        telling: telling
      )
      .play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertEqual(
        error as? ModelDown, ModelDown()
      )
    }
    XCTAssertEqual(telling.words, "")
    XCTAssertEqual(
      game.save?.pending?.told, []
    )
  }

  /// Saved words stay with the unfinished
  /// turn, and resuming adds to them.
  func testSavedWordsResume() async throws {
    let game = kit.campaign()
    let die = FakeDie([9])
    do {
      try await kit.runner(
        [
          .text("You loose the arrow."),
          .call(kit.shot),
          .text("\n\nGone"),
          .fail,
        ],
        die: die
      )
      .play("Shoot", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertEqual(
        error as? ModelDown, ModelDown()
      )
    }
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.pending?.told,
      ["You loose the arrow."]
    )
    let shot = try roll(save)
    XCTAssertEqual(
      try told(save, after: "Shoot"),
      ["You loose the arrow.", shot]
    )
    try await kit.runner(
      [
        .text("It hits."),
        .call(.finish(kit.done)),
      ],
      die: die
    )
    .resume(game)
    XCTAssertEqual(die.rolls, 1)
    let done = try XCTUnwrap(game.save)
    XCTAssertEqual(
      try told(done, after: "Shoot"),
      [
        "You loose the arrow.",
        shot,
        "It hits.",
      ]
    )
  }

  /// Rolls saved before 0.5.0 have no
  /// place, so they come first.
  func testOldRollsComeFirst() throws {
    var save = SeedData.played()
    var pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    pending.told = ["So far."]
    pending.rolls = [
      Roll(
        action: "a",
        label: "Look",
        target: 5,
        result: 6
      ),
    ]
    save.pending = pending
    let look = try roll(save)
    XCTAssertEqual(
      try told(save, after: "Go"),
      [look, "So far."]
    )
  }

  /// An answer with no call ends the turn,
  /// keeping the scene and suggestions.
  func testNoCallEndsTheTurn()
    async throws {
    let game = kit.campaign()
    try await kit.runner(
      [.text("The rain goes on."), .end]
    )
    .play("Wait", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.log.last?.text,
      ["The rain goes on."]
    )
    XCTAssertEqual(
      save.suggestions, Sample.labels(0)
    )
    XCTAssertEqual(save.scene, 0)
  }

  /// Calls the tools don't take fail the
  /// turn, saving nothing.
  func testRefusedCalls() async {
    let calls: [(Cue, ToolError)] = [
      (
        .raw("teleport", "{}"),
        .unknown("teleport")
      ),
      (.raw("roll", "{}"), .invalid("roll")),
      (
        .raw("change", """
          {"action":"a","effects":\
          [{"kind":"fly","amount":1}]}
          """),
        .invalid("fly")
      ),
      (
        .raw("roll", """
          {"action":"a","label":"A",\
          "target":5,"cost":\
          [{"kind":"use","amount":1}]}
          """),
        .invalid("use")
      ),
    ]
    for (cue, expected) in calls {
      let game = kit.campaign()
      await kit.refuse(
        "Go",
        in: game,
        with: ModelNarrator(
          model: ScriptModel([cue])
        ),
        as: expected
      )
      XCTAssertEqual(
        game.save?.pending?.rolls, []
      )
    }
  }

  /// The story shows the words told, then
  /// the draft once there is one.
  func testStoryShowsWordsTold() {
    var save = SeedData.played()
    var pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    pending.told = ["So far."]
    save.pending = pending
    XCTAssertEqual(
      save.story.last?.text, "So far."
    )
    let more = save.story(
      writing: "More\n\nAnd more"
    )
    XCTAssertEqual(
      more.suffix(2).map(\.text),
      ["More", "And more"]
    )
    XCTAssertEqual(
      more.map(\.id),
      Array(0..<more.count)
    )
    pending.draft = kit.done
    save.pending = pending
    XCTAssertEqual(
      save.story.last?.text, "Done."
    )
  }

  /// The sample streams its text a word at
  /// a time, rebuilding it exactly.
  func testSampleWords() {
    let text = ["A b c.", "D e."]
    let words = SampleModel.words(text)
    XCTAssertEqual(words.first, "A")
    XCTAssertEqual(words[1], " b")
    XCTAssertEqual(
      words.joined().paragraphs, text
    )
    XCTAssertEqual(
      "  One\n\n\n\nTwo \n\n".paragraphs,
      ["One", "Two"]
    )
  }

  /// The story's lines after the player's
  /// last `message`, leaving out what a
  /// finished turn changed.
  private func told(
    _ save: Save,
    after message: String
  ) throws -> [String] {
    let lines = save.story.map(\.text)
    let start = try XCTUnwrap(
      lines.lastIndex(of: message)
    )
    var changes = 0
    if save.pending == nil {
      changes = save.log.last?.effects
        .count ?? 0
    }
    return Array(
      lines[(start + 1)...]
        .dropLast(changes)
    )
  }

  /// The summary of the last roll, saved
  /// or pending.
  private func roll(
    _ save: Save
  ) throws -> String {
    let rolls = save.pending?.rolls
      ?? save.log.last?.rolls
    return try XCTUnwrap(rolls?.last)
      .summary
  }
}
