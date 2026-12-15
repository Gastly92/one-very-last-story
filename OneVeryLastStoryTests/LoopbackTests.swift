@testable import OneVeryLastStory
import Network
import XCTest

/// The phone's own address, where the
/// sign-in's answer comes back.
final class LoopbackTests: XCTestCase {
  /// The first visit to the callback page
  /// is the answer; other pages aren't
  /// found.
  func testTakesTheAnswer() async throws {
    let loopback = try Loopback()
    try await loopback.start()
    let answer = Task {
      try await loopback.callback()
    }
    let missing = await visit("/favicon.ico")
    XCTAssertTrue(
      missing.hasPrefix(
        "HTTP/1.1 404 Not Found"
      )
    )
    let page = await visit(
      "/auth/callback?code=c&state=s"
    )
    XCTAssertTrue(
      page.hasPrefix("HTTP/1.1 200 OK")
    )
    let url = try await answer.value
    XCTAssertEqual(
      url.absoluteString,
      SignIn.redirect + "?code=c&state=s"
    )
  }

  /// Cancelling stops waiting, and frees
  /// the port for the next try.
  func testCancel() async throws {
    let loopback = try Loopback()
    try await loopback.start()
    let answer = Task {
      try await loopback.callback()
    }
    answer.cancel()
    do {
      _ = try await answer.value
      XCTFail("an answer came")
    } catch {
      XCTAssertTrue(
        error is CancellationError
      )
    }
    let next = try Loopback()
    try await next.start()
    let waiting = Task {
      try await next.callback()
    }
    waiting.cancel()
    _ = try? await waiting.value
  }

  /// Requests that aren't the answer.
  func testCallbackIn() {
    let requests = [
      "GET /auth/callback?code=c HTTP/1.1",
      "GET /other HTTP/1.1",
      "GET",
      "",
    ]
    let found = requests.map {
      Loopback.callback(in: Data($0.utf8))
    }
    XCTAssertEqual(
      found.map { $0?.path() },
      ["/auth/callback", nil, nil, nil]
    )
    XCTAssertNil(
      Loopback.callback(in: Data([0xFF]))
    )
  }

  /// The page the browser shows.
  func testReply() {
    let done = String(
      bytes: Loopback.reply(found: true),
      encoding: .utf8
    ) ?? ""
    XCTAssertTrue(
      done.contains("You’re signed in.")
    )
    XCTAssertTrue(
      done.contains("Connection: close")
    )
    let missing = String(
      bytes: Loopback.reply(found: false),
      encoding: .utf8
    ) ?? ""
    XCTAssertTrue(
      missing.hasPrefix("HTTP/1.1 404")
    )
    XCTAssertTrue(
      missing.hasSuffix(
        "Content-Length: 0\r\n"
          + "Connection: close\r\n\r\n"
      )
    )
  }

  /// Which listener states end starting.
  func testEnd() {
    let busy = NWError.posix(.EADDRINUSE)
    XCTAssertEqual(
      Loopback.end(of: .failed(busy)), busy
    )
    XCTAssertEqual(
      Loopback.end(of: .waiting(busy)), busy
    )
    XCTAssertEqual(
      Loopback.end(of: .ready), .some(nil)
    )
    XCTAssertNil(Loopback.end(of: .setup))
  }
}

/// Where credentials are kept.
final class VaultTests: XCTestCase {
  /// The Keychain keeps one item, under a
  /// service of the tests' own.
  func testKeychain() {
    let keychain = Keychain(
      service: "oneverylaststory.tests"
    )
    keychain.write(nil)
    XCTAssertNil(keychain.read())
    keychain.write(Data("one".utf8))
    keychain.write(Data("two".utf8))
    XCTAssertEqual(
      keychain.read(), Data("two".utf8)
    )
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
    do {
      _ = try await Offline().send(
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
