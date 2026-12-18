@testable import OneVeryLastStory
import XCTest

/// The install's ID that the sign-in sends
/// as `ext_agent_host_id`.
final class HostIDTests: XCTestCase {
  /// A new install gets a lowercase UUIDv4
  /// in `urn:uuid:` form.
  func testNewHost() throws {
    let host = ChatGPTAccount.fake()
      .stored().host
    XCTAssertTrue(
      host.hasPrefix(HostID.prefix)
    )
    let bare = String(
      host.dropFirst(HostID.prefix.count)
    )
    let id = try XCTUnwrap(
      UUID(uuidString: bare)
    )
    XCTAssertEqual(
      bare, id.uuidString.lowercased()
    )
  }

  /// An ID kept bare by 0.5.1 is put in
  /// that form, and kept that way.
  func testOldHost() {
    let old = "83CF90BA-7803-4584-B4FC"
      + "-49F1B7BF4F71"
    let account = ChatGPTAccount.fake(
      Credentials(host: old)
    )
    let fixed = "urn:uuid:83cf90ba-7803"
      + "-4584-b4fc-49f1b7bf4f71"
    XCTAssertEqual(
      account.stored().host, fixed
    )
    let data = account.vault.read()
    let saved = data.flatMap {
      try? JSONDecoder().decode(
        Credentials.self, from: $0
      )
    }
    XCTAssertEqual(saved?.host, fixed)
  }

  /// Any other ID is left as it is.
  func testOtherHost() {
    XCTAssertEqual(
      HostID.fixed("urn:uuid:x"),
      "urn:uuid:x"
    )
    XCTAssertEqual(
      HostID.fixed("host"), "host"
    )
  }
}
