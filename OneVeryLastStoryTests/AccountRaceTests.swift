@testable import OneVeryLastStory
import XCTest

/// Signing out, or in again, while a
/// refresh is on its way back.
final class AccountRaceTests: XCTestCase {
  private let soon = Credentials.signedIn(
    .sample(
      expiry: testNow.addingTimeInterval(30)
    )
  )

  /// A sign-out during a refresh stays
  /// signed out, and the refresh's token
  /// isn't handed out.
  func testSignOutDuringRefresh() async {
    let held = HeldTransport(
      [
        .refreshed("next"), .discovery,
        Reply(lines: []),
      ]
    )
    let account = ChatGPTAccount.fake(
      soon, held
    )
    let pending = Task {
      try await account.token()
    }
    await held.hold.sent()
    let confirmed = await account.signOut()
    XCTAssertTrue(confirmed)
    await held.hold.release()
    do {
      _ = try await pending.value
      XCTFail("no error")
    } catch {
      XCTAssertEqual(
        error as? ChatGPTError, .signedOut
      )
    }
    XCTAssertNil(account.session)
  }

  /// A new sign-in during a refresh keeps
  /// the new session, whether the refresh
  /// worked or found its token gone; the
  /// old caller's work ends (a turn shows
  /// "try again") without the new token.
  func testNewSignInDuringRefresh()
    async throws {
    for answer in [
      Reply.refreshed("next"),
      .oauth(400, "refresh_token_reused"),
    ] {
      let held = HeldTransport([answer])
      let account = ChatGPTAccount.fake(
        soon, held
      )
      let pending = Task {
        try await account.token()
      }
      await held.hold.sent()
      var newer = Session.sample()
      newer.access = "newer access"
      newer.refresh = "newer refresh"
      account.save(.signedIn(newer))
      await held.hold.release()
      do {
        let token = try await pending.value
        XCTFail("old caller got \(token)")
      } catch {
        XCTAssertNil(error as? ChatGPTError)
        XCTAssertEqual(
          TurnProblem(error), .failed
        )
      }
      XCTAssertEqual(account.session, newer)
      let next = try await account.token()
      XCTAssertEqual(next, "newer access")
    }
  }
}

/// Holds the first request's answer until
/// `release()`.
actor Hold {
  private var arrived = false
  private var arrival:
    CheckedContinuation<Void, Never>?
  private var gate:
    CheckedContinuation<Void, Never>?

  /// Waits until the held request is sent.
  func sent() async {
    guard !arrived else {
      return
    }
    await withCheckedContinuation {
      arrival = $0
    }
  }

  /// Lets the held answer through.
  func release() {
    gate?.resume()
    gate = nil
  }

  /// Waits here on the first request only.
  func pass() async {
    guard !arrived else {
      return
    }
    arrived = true
    arrival?.resume()
    arrival = nil
    await withCheckedContinuation {
      gate = $0
    }
  }
}

/// Answers from `replies` like
/// `FakeTransport`, holding the first
/// answer until the test releases it.
struct HeldTransport: Transport {
  let replies: Replies
  let hold = Hold()

  init(_ replies: [Reply]) {
    self.replies = Replies(replies)
  }

  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int {
    let reply = await replies.next(request)
    await hold.pass()
    for text in reply.lines {
      try line(reply.status, text)
    }
    return reply.status
  }
}
