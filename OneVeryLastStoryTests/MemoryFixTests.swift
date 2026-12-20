@testable import OneVeryLastStory
import XCTest

/// A corrected turn's summary: the
/// narrator sees the one it gave, and its
/// correction may replace it.
@MainActor
final class MemoryFixTests: XCTestCase {
  private let kit = TurnKit()
  private let told = "You pocket 2 gold."

  /// Plays a turn that tells of gold it
  /// didn't stage, summed up as "Old.",
  /// then corrects it with `fix`. Returns
  /// the saved summary and what the
  /// correction was asked.
  private func corrected(
    _ fix: String
  ) async throws -> (String?, String) {
    let game = kit.campaign()
    let ending = Ending(
      text: [],
      suggestions: ["Go"],
      scene: 0,
      gist: "Old.",
      met: []
    )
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
    let gold = Review.changes(
      [.gainGold(2)], evidence: told
    )
    try await kit.runner(
      kit.chatGPT(transport),
      reviewer: ScriptReviewer([gold, gold])
    )
    .play("Search", in: game)
    let sent = await transport.replies
      .requests
    let asked = try XCTUnwrap(sent.last)
      .prompt()
    return (game.save?.log.last?.gist, asked)
  }

  /// A correction with no summary keeps
  /// the draft's; one with a summary
  /// replaces it, with or without new
  /// text.
  func testSummaries() async throws {
    let gold = #"[{"kind": "add", "#
      + #""item": "gold", "amount": 2}]"#
    let (kept, asked) = try await corrected(
      #"{"effects": \#(gold)}"#
    )
    XCTAssertEqual(kept, "Old.")
    XCTAssertTrue(
      asked.contains(
        "Your summary of the turn: Old."
      )
    )
    let (new, _) = try await corrected(
      #"{"effects": \#(gold), "#
        + #""summary": "New."}"#
    )
    XCTAssertEqual(new, "New.")
    let (rewritten, _) = try await corrected(
      #"{"effects": \#(gold), "#
        + #""text": ["You find 2 gold."], "#
        + #""summary": "Found."}"#
    )
    XCTAssertEqual(rewritten, "Found.")
  }
}
