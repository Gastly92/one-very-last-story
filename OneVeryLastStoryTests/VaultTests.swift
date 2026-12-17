@testable import OneVeryLastStory
import XCTest

/// Where credentials are kept.
final class VaultTests: XCTestCase {
  /// The Keychain keeps one item, under a
  /// service of the tests' own. A build
  /// that isn't signed (CI's simulator) has
  /// no Keychain: there it keeps nothing.
  func testKeychain() {
    let keychain = Keychain(
      service: "oneverylaststory.tests"
    )
    keychain.write(nil)
    XCTAssertNil(keychain.read())
    keychain.write(Data("one".utf8))
    let added = keychain.save(
      Data("two".utf8)
    )
    let kept = added == errSecSuccess
      ? Data("two".utf8) : nil
    let answers = [
      errSecSuccess,
      errSecMissingEntitlement,
    ]
    XCTAssertTrue(answers.contains(added))
    XCTAssertEqual(keychain.read(), kept)
    keychain.write(nil)
    XCTAssertNil(keychain.read())
  }

  func testMemory() throws {
    let vault = MemoryVault()
    XCTAssertNil(vault.read())
    vault.write(Data("one".utf8))
    XCTAssertEqual(
      vault.read(), Data("one".utf8)
    )
    let kept = MemoryVault(
      Credentials(host: "h")
    )
    let data = try XCTUnwrap(kept.read())
    XCTAssertEqual(
      try JSONDecoder().decode(
        Credentials.self, from: data
      ),
      Credentials(host: "h")
    )
  }

  /// UI and snapshot tests never reach the
  /// network.
  func testOffline() async {
    let request = URLRequest(
      url: URL(filePath: "/")
    )
    let transport: any Transport = Offline()
    do {
      _ = try await transport.send(
        request
      ) { _, _ in
        // Nothing comes.
      }
      XCTFail("sent")
    } catch {
      XCTAssertEqual(
        (error as? URLError)?.code,
        .notConnectedToInternet
      )
    }
  }
}
