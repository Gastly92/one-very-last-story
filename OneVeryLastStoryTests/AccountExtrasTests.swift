@testable import OneVeryLastStory
import XCTest

/// What a signed-in account does besides
/// sign in: retrying a revoke, naming its
/// model.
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

  /// The model's name is the first one the
  /// account lists.
  func testModel() async throws {
    let account = ChatGPTAccount.fake(
      .signedIn(), FakeTransport([.models])
    )
    let name = try await account.model()
    XCTAssertEqual(name, "GPT Test")
  }
}
