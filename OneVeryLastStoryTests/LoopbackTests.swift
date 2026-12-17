import Network
@testable import OneVeryLastStory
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

  /// An answer that comes in pieces is
  /// read whole; a request that never ends
  /// its first line is answered at the
  /// limit.
  func testAnswerInPieces() async throws {
    let loopback = try Loopback()
    try await loopback.start()
    let answer = Task {
      try await loopback.callback()
    }
    let page = await visit(
      "/auth/callback?code=c&state=s",
      cut: 18
    )
    XCTAssertTrue(
      page.hasPrefix("HTTP/1.1 200 OK")
    )
    let url = try await answer.value
    XCTAssertEqual(
      url.absoluteString,
      SignIn.redirect + "?code=c&state=s"
    )
    let long = Data(
      repeating: 0x61, count: Loopback.limit
    )
    XCTAssertTrue(Loopback.isWhole(long))
    XCTAssertFalse(
      Loopback.isWhole(long.dropLast())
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
    let starting: NWError?? =
      Loopback.end(of: .setup)
    XCTAssertEqual(starting, .none)
  }
}
