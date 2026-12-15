@testable import OneVeryLastStory
import XCTest

/// Sign in with ChatGPT's page, its answer
/// and its token requests.
final class SignInTests: XCTestCase {
  private let attempt = Attempt(
    client: nil,
    host: "host",
    verifier: "dBjftJeZ4CVP-mJ92K1qUiZ4"
      + "D1NLuT5O1ohGh5FjQ4s",
    state: "state",
    nonce: "nonce"
  )

  /// The answer's address, with `query`.
  private func answer(
    _ query: String
  ) throws -> URL {
    try XCTUnwrap(
      URL(string: SignIn.redirect + query)
    )
  }

  /// RFC 7636's example, and fresh values.
  func testChallenge() {
    XCTAssertEqual(
      attempt.challenge,
      "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbu"
        + "GJSstw-cM"
    )
    let fresh = Attempt(
      client: "id", host: "host"
    )
    XCTAssertEqual(fresh.verifier.count, 43)
    XCTAssertNotEqual(
      fresh.state, fresh.nonce
    )
  }

  /// A first sign-in registers the app;
  /// later ones use the issued ID.
  func testPage() throws {
    let first = query(try attempt.page())
    XCTAssertEqual(
      first["client_id"], SignIn.register
    )
    XCTAssertEqual(
      first["agent_name_hint"], SignIn.name
    )
    XCTAssertEqual(
      first["redirect_uri"],
      "http://127.0.0.1:1455/auth/callback"
    )
    XCTAssertEqual(
      first["code_challenge"],
      attempt.challenge
    )
    XCTAssertEqual(
      first["code_challenge_method"], "S256"
    )
    XCTAssertEqual(first["state"], "state")
    XCTAssertEqual(first["nonce"], "nonce")
    XCTAssertEqual(
      first["ext_agent_host_id"], "host"
    )
    XCTAssertEqual(
      first["resource"], SignIn.resource
    )
    XCTAssertEqual(
      first["scope"]?.contains(
        SignIn.planScope
      ),
      true
    )
    let later = Attempt(
      client: "oaiapp_1", host: "host"
    )
    let again = query(try later.page())
    XCTAssertEqual(
      again["client_id"], "oaiapp_1"
    )
    XCTAssertNil(again["agent_name_hint"])
  }

  /// The answer's grant, and the answers
  /// that aren't one.
  func testGrant() throws {
    let good = try attempt.grant(
      from: answer(
        "?code=c&state=state&client_id=new"
      )
    )
    XCTAssertEqual(
      good, Grant(code: "c", client: "new")
    )
    let later = Attempt(
      client: "old",
      host: "host",
      state: "state"
    )
    XCTAssertEqual(
      try later.grant(
        from: answer("?code=c&state=state")
      ),
      Grant(code: "c", client: "old")
    )
    let refused: [(String, SignInError)] = [
      ("?error=access_denied", .declined),
      ("?error=boom", .failed("boom")),
      ("?code=c&state=other", .badState),
      ("?state=state", .failed("no_code")),
      ("?code=c&state=state", .unregistered),
      ("", .badState),
    ]
    for (text, error) in refused {
      XCTAssertThrowsError(
        try attempt.grant(from: answer(text))
      ) {
        XCTAssertEqual(
          $0 as? SignInError, error, text
        )
      }
    }
    XCTAssertThrowsError(
      try later.grant(
        from: answer(
          "?code=c&state=state&client_id=x"
        )
      )
    ) {
      XCTAssertEqual(
        $0 as? SignInError, .badClient
      )
    }
  }

  /// Base64url both ways.
  func testBase64URL() {
    let data = Data([0xFB, 0xFF, 0xBF])
    XCTAssertEqual(data.base64URL, "-_-_")
    XCTAssertEqual(
      Data(base64URL: "-_-_"), data
    )
    XCTAssertEqual(
      Data(base64URL: "YQ"), Data("a".utf8)
    )
    XCTAssertNil(Data(base64URL: "*"))
  }
}
