@testable import OneVeryLastStory
import XCTest

/// Turns the live narrator plays on the
/// user's ChatGPT plan, against a fake
/// server.
@MainActor
final class ChatGPTTests: XCTestCase {
  private let kit = TurnKit()

  /// A shot, then the turn's end: two
  /// answers after the model list.
  private func shotThenDone()
    -> FakeTransport {
    FakeTransport(
      [
        .models,
        .answer(
          [
            "event: response.created",
            SSE.text("You loose"),
            SSE.text(" the arrow."),
            SSE.call(kit.shot),
          ]
        ),
        .answer(
          [
            SSE.text("\n\nIt flies wide."),
            SSE.call(.finish(kit.done)),
          ]
        ),
      ]
    )
  }

  /// The model's words and calls play the
  /// turn, as a scripted model's would.
  func testPlaysATurn() async throws {
    let game = kit.campaign()
    try await kit.runner(
      kit.chatGPT(shotThenDone()),
      FakeDie([3])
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
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(save.suggestions, ["Go"])
  }

  /// The models are listed once; each
  /// answer is a streamed, unstored request
  /// with the first listed model and the
  /// app's tools.
  func testRequests() async throws {
    let transport = shotThenDone()
    try await kit.runner(
      kit.chatGPT(transport), FakeDie([3])
    )
    .play("Shoot", in: kit.campaign())
    let sent = await transport.replies
      .requests
    XCTAssertEqual(
      sent.map(\.url?.lastPathComponent),
      ["models", "responses", "responses"]
    )
    XCTAssertEqual(
      sent.map(\.httpMethod),
      ["GET", "POST", "POST"]
    )
    let answer = try XCTUnwrap(sent.last)
    XCTAssertEqual(
      answer.value(
        forHTTPHeaderField: "Authorization"
      ),
      "Bearer token"
    )
    XCTAssertEqual(
      answer.value(
        forHTTPHeaderField: "Content-Type"
      ),
      "application/json"
    )
    let body = try answer.json()
    XCTAssertEqual(
      body["model"] as? String, "gpt-test"
    )
    XCTAssertFalse(
      try XCTUnwrap(body["store"] as? Bool)
    )
    XCTAssertTrue(
      try XCTUnwrap(body["stream"] as? Bool)
    )
    XCTAssertEqual(
      body["instructions"] as? String,
      ChatGPT.instructions
    )
    let tools = body["tools"]
      as? [[String: Any]]
    XCTAssertEqual(
      tools?.map { $0["name"] as? String },
      ["roll", "change", "finish"]
    )
  }

  /// Each prompt carries the story, the
  /// character as staged, the player's
  /// message and the turn so far.
  func testPrompts() async throws {
    let game = kit.campaign()
    let transport = shotThenDone()
    try await kit.runner(
      kit.chatGPT(transport), FakeDie([3])
    )
    .play("Shoot", in: game)
    let sent = await transport.replies
      .requests
    let first = try sent[1].prompt()
    let second = try sent[2].prompt()
    let opening = try XCTUnwrap(
      Save.start().story.first?.text
    )
    XCTAssertTrue(first.contains(opening))
    XCTAssertTrue(
      first.contains("The player: Shoot")
    )
    XCTAssertTrue(
      first.contains("arrow ×5")
    )
    XCTAssertTrue(
      second.contains("arrow ×4")
    )
    let shot = try XCTUnwrap(
      game.save?.log.last?.rolls.first
    )
    XCTAssertTrue(
      second.contains(shot.summary)
    )
    XCTAssertTrue(
      second.contains(
        "You wrote: You loose the arrow."
      )
    )
  }

  /// The live narrator plays only once
  /// signed in, which comes later.
  func testLiveNeedsSignIn() async {
    await kit.refuse(
      "Go",
      in: kit.campaign(),
      with: Narrators.make(live: true),
      as: ChatGPTError.signedOut
    )
  }
}
