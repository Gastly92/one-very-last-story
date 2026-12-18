@testable import OneVeryLastStory
import XCTest

/// What a signed-in account does besides
/// sign in: retrying a revoke, listing its
/// models.
final class AccountExtrasTests: XCTestCase {
  /// A revoke that fails on the way (or at
  /// ChatGPT's end) is tried again; one
  /// ChatGPT turns down isn't.
  func testRevokeRetry() async {
    let busy = Reply(status: 503, lines: [])
    let retried = ChatGPTAccount.fake(
      .signedIn(),
      FakeTransport(
        [
          .discovery, busy,
          .discovery, Reply(lines: []),
        ]
      )
    )
    let later = await retried.signOut()
    XCTAssertTrue(later)
    let turnedDown = FakeTransport(
      [.discovery, .oauth(400, "invalid")]
    )
    let account = ChatGPTAccount.fake(
      .signedIn(), turnedDown
    )
    let refused = await account.signOut()
    XCTAssertFalse(refused)
    let sent = await turnedDown.replies
      .requests
    XCTAssertEqual(sent.count, 2)
  }

  /// The models are the ones the account
  /// lists (hidden ones left out).
  func testModels() async throws {
    let account = ChatGPTAccount.fake(
      .signedIn(), FakeTransport([.models])
    )
    let names = try await account.models()
      .map(\.displayName)
    XCTAssertEqual(names, ["GPT Test"])
  }
}
