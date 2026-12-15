@testable import OneVeryLastStory
import XCTest

/// The ChatGPT sign-in kept on the phone:
/// finishing one, refreshing, signing out.
final class ChatGPTAccountTests: XCTestCase {
  /// The answer to `attempt`.
  private func answer(
    _ attempt: Attempt,
    client: String = "oaiapp_test"
  ) throws -> URL {
    try XCTUnwrap(
      URL(
        string: SignIn.redirect
          + "?code=c&state=\(attempt.state)"
          + "&client_id=\(client)"
      )
    )
  }

  /// The first use gives the install an ID
  /// it keeps.
  func testStored() async {
    let account = ChatGPTAccount.fake()
    let first = account.stored()
    XCTAssertNil(first.session)
    XCTAssertEqual(account.stored(), first)
    let attempt = await account.attempt()
    XCTAssertEqual(attempt.host, first.host)
    XCTAssertNil(attempt.client)
    XCTAssertEqual(
      Session.sample().name,
      "player@example.com"
    )
    var nameless = Session.sample()
    nameless.email = nil
    XCTAssertEqual(
      nameless.name, "your ChatGPT account"
    )
  }

  /// A sign-in trades the code for tokens
  /// and keeps them, with the issued ID.
  func testFinish() async throws {
    let transport = FakeTransport([])
    let account = ChatGPTAccount.fake(
      nil, transport
    )
    let attempt = await account.attempt()
    await transport.replies.add(
      .tokens(nonce: attempt.nonce)
    )
    try await account.finish(
      answer(attempt), attempt
    )
    let kept = account.stored()
    XCTAssertEqual(
      kept.client, "oaiapp_test"
    )
    XCTAssertEqual(
      kept.session,
      Session(
        client: "oaiapp_test",
        access: "access",
        refresh: "refresh",
        expiry: testNow
          .addingTimeInterval(3600),
        subject: "user-1",
        email: "player@example.com"
      )
    )
    let token = try await account.token()
    XCTAssertEqual(token, "access")
    let sent = await transport.replies
      .requests
    XCTAssertEqual(sent.count, 1)
  }

  /// Sign-ins that don't finish keep no
  /// tokens, but keep the issued ID.
  func testRefusedFinish() async throws {
    let cases: [(Reply, SignInError)] = [
      (
        .tokens(
          nonce: "x", scope: "openid"
        ),
        .notAllowed
      ),
      (
        .tokens(nonce: "x", refresh: nil),
        .badToken
      ),
      (
        .tokens(nonce: "x", withID: false),
        .badToken
      ),
      (.tokens(nonce: "other"), .badToken),
      (
        .oauth(400, "invalid_grant"),
        .expired
      ),
    ]
    for (reply, expected) in cases {
      let account = ChatGPTAccount.fake(
        nil, FakeTransport([reply])
      )
      let attempt = Attempt(
        client: nil, host: "h", nonce: "x"
      )
      do {
        try await account.finish(
          answer(attempt), attempt
        )
        XCTFail("finished: \(expected)")
      } catch {
        XCTAssertEqual(
          error as? SignInError, expected
        )
      }
      XCTAssertNil(account.session)
      XCTAssertEqual(
        account.stored().client,
        "oaiapp_test"
      )
    }
  }

  /// An access token close to its end is
  /// refreshed, once for callers at the
  /// same time; a refresh token may
  /// rotate.
  func testRefresh() async throws {
    let soon = Session.sample(
      expiry: testNow.addingTimeInterval(30)
    )
    let transport = FakeTransport(
      [.refreshed()]
    )
    let account = ChatGPTAccount.fake(
      .signedIn(soon), transport
    )
    async let first = account.token()
    async let second = account.token()
    let tokens = try await [first, second]
    XCTAssertEqual(
      tokens, ["new access", "new access"]
    )
    XCTAssertEqual(
      account.session?.refresh, "refresh"
    )
    let sent = await transport.replies
      .requests
    XCTAssertEqual(sent.count, 1)

    let rotating = ChatGPTAccount.fake(
      .signedIn(soon),
      FakeTransport([.refreshed("next")])
    )
    _ = try await rotating.token()
    XCTAssertEqual(
      rotating.session?.refresh, "next"
    )
    XCTAssertEqual(
      rotating.session?.expiry,
      testNow.addingTimeInterval(3600)
    )
  }

  /// A refresh token gone for good signs
  /// out; a passing failure keeps it.
  func testRefreshFails() async {
    let soon = Credentials.signedIn(
      .sample(
        expiry: testNow
          .addingTimeInterval(30)
      )
    )
    let ended = ChatGPTAccount.fake(
      soon,
      FakeTransport(
        [.oauth(400, "refresh_token_reused")]
      )
    )
    await assertThrows(
      ChatGPTError.signedOut
    ) {
      _ = try await ended.token()
    }
    XCTAssertNil(ended.session)
    let passing = ChatGPTAccount.fake(
      soon, FakeTransport([])
    )
    await assertThrows(
      SignInError.failed("500")
    ) {
      _ = try await passing.token()
    }
    XCTAssertNotNil(passing.session)
    await assertThrows(
      ChatGPTError.signedOut
    ) {
      _ = try await ChatGPTAccount.fake()
        .token()
    }
  }

  /// Signing out forgets the tokens, keeps
  /// the IDs, and says whether ChatGPT
  /// confirmed it.
  func testSignOut() async throws {
    let transport = FakeTransport(
      [.discovery, Reply(lines: [])]
    )
    let account = ChatGPTAccount.fake(
      .signedIn(), transport
    )
    let confirmed = await account.signOut()
    XCTAssertTrue(confirmed)
    XCTAssertNil(account.session)
    XCTAssertEqual(
      account.stored().client, "oaiapp_test"
    )
    XCTAssertEqual(
      account.stored().host, "host"
    )
    let sent = await transport.replies
      .requests
    XCTAssertEqual(
      sent.last?.url?.absoluteString,
      "https://auth.openai.com/api/accounts/"
        + "oauth/revoke"
    )
    let again = await account.signOut()
    XCTAssertTrue(again)
    let unconfirmed = ChatGPTAccount.fake(
      .signedIn(), FakeTransport([])
    )
    let refused = await unconfirmed.signOut()
    XCTAssertFalse(refused)
    XCTAssertNil(unconfirmed.session)
  }

  /// Fails unless `work` throws `expected`.
  private func assertThrows<E>(
    _ expected: E,
    line: UInt = #line,
    _ work: () async throws -> Void
  ) async where E: Error & Equatable {
    do {
      try await work()
      XCTFail("no error", line: line)
    } catch {
      XCTAssertEqual(
        error as? E, expected, line: line
      )
    }
  }
}
