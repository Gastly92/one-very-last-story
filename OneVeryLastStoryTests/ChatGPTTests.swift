@testable import OneVeryLastStory
import SwiftUI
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

  /// Plays a shot, then the turn's end,
  /// returning what was sent.
  private func requests() async throws
    -> [URLRequest] {
    let transport = shotThenDone()
    try await kit.runner(
      kit.chatGPT(transport), FakeDie([3])
    )
    .play("Shoot", in: kit.campaign())
    return await transport.replies.requests
  }

  /// The models are listed once; each
  /// answer is a JSON request with the
  /// account's token.
  func testRequests() async throws {
    let sent = try await requests()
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
  }

  /// Each answer is streamed and unstored,
  /// with the first listed model and the
  /// app's tools in their namespace.
  func testBody() async throws {
    let sent = try await requests()
    let body = try XCTUnwrap(sent.last)
      .json()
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
    let tools = try XCTUnwrap(
      body["tools"] as? [[String: Any]]
    )
    XCTAssertEqual(tools.count, 1)
    let story = try XCTUnwrap(tools.first)
    XCTAssertEqual(
      story["type"] as? String, "namespace"
    )
    XCTAssertEqual(
      story["name"] as? String, "story"
    )
    let functions = story["tools"]
      as? [[String: Any]]
    let names = functions?.map {
      $0["name"] as? String
    }
    XCTAssertEqual(
      names, ["roll", "change", "finish"]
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

  /// The live narrator plays only while
  /// signed in; once the sign-in ends (here
  /// ChatGPT refuses a refresh for good),
  /// turns go back to the sample.
  func testLiveNeedsSignIn() async {
    let soon = Session.sample(
      expiry: testNow.addingTimeInterval(30)
    )
    let account = ChatGPTAccount.fake(
      .signedIn(soon),
      FakeTransport(
        [.oauth(400, "invalid_grant")]
      )
    )
    XCTAssertTrue(
      isLive(true, account)
    )
    XCTAssertFalse(
      isLive(false, FakeAccess())
    )
    await kit.refuse(
      "Go",
      in: kit.campaign(),
      with: Narrators.make(
        live: true, access: account
      ),
      as: ChatGPTError.signedOut
    )
    XCTAssertFalse(
      isLive(true, account)
    )
    XCTAssertFalse(
      isLive(true, NoAccess())
    )
    XCTAssertThrowsError(
      try NoAccess().token()
    )
    // Screens have no account unless one
    // is passed in.
    XCTAssertTrue(
      EnvironmentValues().chatGPT
        is NoAccess
    )
  }

  /// Whether `Narrators.make` picks the
  /// live narrator.
  private func isLive(
    _ live: Bool,
    _ access: any ChatGPTAccess
  ) -> Bool {
    let narrator = Narrators.make(
      live: live, access: access
    ) as? ModelNarrator
    return narrator?.model is ChatGPTModel
  }
}
