@testable import OneVeryLastStory
import XCTest

/// A corrected turn's memory: the narrator
/// sees the summary and journal entries it
/// gave, and its correction may replace
/// them, so what a correction undid isn't
/// remembered.
@MainActor
final class MemoryFixTests: XCTestCase {
  private let kit = TurnKit()
  private let told = "You pocket 2 gold."
  private let gold = #"[{"kind": "add", "#
    + #""item": "gold", "amount": 2}]"#
  /// What the draft noted, wrongly.
  private let took = Figure(
    name: "Silver key",
    kind: .thing,
    note: "You took it."
  )

  /// Plays a turn that tells of gold it
  /// didn't stage, summed up as "Old." and
  /// noting `took`, then corrects it with
  /// the gold and `more` (JSON members).
  /// Returns the save and what the
  /// correction was asked.
  private func corrected(
    _ more: String = ""
  ) async throws -> (Save, String) {
    let game = kit.campaign()
    let ending = Ending(
      text: [],
      suggestions: ["Go"],
      scene: 0,
      gist: "Old.",
      met: [took]
    )
    let fix = #"{"effects": \#(gold)"#
      + more + "}"
    let transport = FakeTransport(
      [
        .models,
        .answer(
          [
            SSE.text(told),
            SSE.call(.finish(ending)),
          ]
        ),
        Reply.correct(fix),
      ]
    )
    let read = Review.changes(
      [.gainGold(2)], evidence: told
    )
    try await kit.runner(
      kit.chatGPT(transport),
      reviewer: ScriptReviewer([read, read])
    )
    .play("Search", in: game)
    let sent = await transport.replies
      .requests
    let asked = try XCTUnwrap(sent.last)
      .prompt()
    return (try XCTUnwrap(game.save), asked)
  }

  /// A correction with no summary keeps
  /// the draft's; one with a summary
  /// replaces it, with or without new
  /// text.
  func testSummaries() async throws {
    let (kept, asked) = try await corrected()
    XCTAssertEqual(
      kept.log.last?.gist, "Old."
    )
    XCTAssertTrue(
      asked.contains(
        "Your summary of the turn: Old."
      )
    )
    let (new, _) = try await corrected(
      #", "summary": "New.""#
    )
    XCTAssertEqual(
      new.log.last?.gist, "New."
    )
    let (rewritten, _) = try await corrected(
      #", "text": ["You find 2 gold."], "#
        + #""summary": "Found.""#
    )
    XCTAssertEqual(
      rewritten.log.last?.gist, "Found."
    )
  }

  /// A correction with no `met` keeps the
  /// draft's entries; one with `met`
  /// replaces them, and an empty one drops
  /// them, so the superseded note is
  /// neither saved nor sent next turn.
  func testJournal() async throws {
    let (kept, asked) = try await corrected()
    XCTAssertEqual(kept.journal, [took])
    XCTAssertTrue(
      asked.contains(
        "Silver key (thing): You took it."
      )
    )
    let (fixed, _) = try await corrected(
      #", "met": [{"name": "Silver key", "#
        + #""kind": "thing", "#
        + #""note": "Left in the lock."}]"#
    )
    XCTAssertEqual(
      fixed.journal.map(\.note),
      ["Left in the lock."]
    )
    XCTAssertFalse(
      next(fixed).contains("You took it.")
    )
    let (dropped, _) = try await corrected(
      #", "text": ["You find 2 gold."], "#
        + #""met": []"#
    )
    XCTAssertEqual(dropped.journal, [])
    XCTAssertFalse(
      next(dropped).contains("Silver key")
    )
  }

  /// The next turn's prompt on `save`.
  private func next(_ save: Save) -> String {
    ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: Pending(
          id: "t",
          start: save.revision,
          message: "Wait"
        ),
        staged: save,
        telling: Telling()
      )
    )
  }
}
