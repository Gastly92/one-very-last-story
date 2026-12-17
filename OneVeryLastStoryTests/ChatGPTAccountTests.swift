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
    for reply in [
      .tokens(nonce: attempt.nonce),
      .discovery, .keys,
    ] as [Reply] {
      await transport.replies.add(reply)
    }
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
        email: "player@example.com"
      )
    )
    let token = try await account.token()
    XCTAssertEqual(token, "access")
    let sent = await transport.replies
      .requests
    XCTAssertEqual(
      sent.last?.url?.lastPathComponent,
      "jwks.json"
    )
  }

  /// Token replies (each followed by the
  /// discovery document and keys) that
  /// don't finish a sign-in, and why.
  private func refusals()
    -> [([Reply], SignInError)] {
    let noKeys = Reply(
      lines: [#"{"keys": []}"#]
    )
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
    // Signed with a key OpenAI doesn't
    // list.
    let unlisted: [Reply] = [
      .tokens(nonce: "x"), .discovery,
      noKeys,
    ]
    return cases.map {
      ([$0.0, .discovery, .keys], $0.1)
    } + [(unlisted, .badToken)]
  }

  /// Sign-ins that don't finish keep no
  /// tokens, but keep the issued ID.
  func testRefusedFinish() async {
    for (replies, expected) in refusals() {
      let account = ChatGPTAccount.fake(
        nil, FakeTransport(replies)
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
  func testSignOut() async {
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
    let failed = await unconfirmed.signOut()
    XCTAssertFalse(failed)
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
