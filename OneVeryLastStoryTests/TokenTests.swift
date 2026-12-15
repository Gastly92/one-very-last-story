@testable import OneVeryLastStory
import XCTest

/// The token endpoint's requests and
/// answers.
final class TokenTests: XCTestCase {
  private let grant = Grant(
    code: "c", client: "oaiapp_1"
  )

  /// A request's form body.
  private func form(
    _ request: URLRequest
  ) throws -> String {
    let body = try XCTUnwrap(
      request.httpBody
    )
    return String(
      bytes: body, encoding: .utf8
    ) ?? ""
  }

  func testExchange() throws {
    let attempt = Attempt(
      client: nil, host: "h", verifier: "v"
    )
    let request = try SignIn.exchange(
      grant, attempt
    )
    XCTAssertEqual(
      request.httpMethod, "POST"
    )
    XCTAssertEqual(
      request.url?.absoluteString,
      "https://auth.openai.com/api/accounts/"
        + "oauth/token"
    )
    XCTAssertEqual(
      request.value(
        forHTTPHeaderField: "Content-Type"
      ),
      "application/x-www-form-urlencoded"
    )
    XCTAssertEqual(
      try form(request),
      "grant_type=authorization_code"
        + "&client_id=oaiapp_1&code=c"
        + "&code_verifier=v&redirect_uri="
        + "http%3A%2F%2F127.0.0.1%3A1455"
        + "%2Fauth%2Fcallback&resource="
        + "https%3A%2F%2Fapi.openai.com%2Fv1"
    )
  }

  func testRefreshAndRevoke() throws {
    let refresh = try SignIn.refresh(
      "r t", client: "oaiapp_1"
    )
    XCTAssertEqual(
      try form(refresh),
      "grant_type=refresh_token"
        + "&client_id=oaiapp_1"
        + "&refresh_token=r%20t&resource="
        + "https%3A%2F%2Fapi.openai.com%2Fv1"
    )
    let url = try XCTUnwrap(
      URL(string: "https://example.com/r")
    )
    let revoke = SignIn.revoke(
      "r", client: "oaiapp_1", at: url
    )
    XCTAssertEqual(revoke.url, url)
    XCTAssertEqual(
      try form(revoke),
      "token=r&token_type_hint=refresh_token"
        + "&client_id=oaiapp_1"
    )
  }

  /// Gone-for-good codes end the sign-in;
  /// anything else is a failure.
  func testFailure() {
    XCTAssertEqual(
      SignIn.failure(
        status: 400,
        body: #"{"error": "invalid_grant"}"#
      ),
      .expired
    )
    XCTAssertEqual(
      SignIn.failure(
        status: 401,
        body: #"{"error": "invalid_client"}"#
      ),
      .failed("invalid_client")
    )
    XCTAssertEqual(
      SignIn.failure(status: 502, body: ""),
      .failed("502")
    )
  }

  /// The ID token checks out only for this
  /// client, nonce and time.
  func testIdentity() throws {
    let good = IDToken.claims(
      nonce: "n", client: "oaiapp_1"
    )
    let who = try SignIn.identity(
      IDToken.make(good),
      client: "oaiapp_1",
      nonce: "n",
      now: testNow
    )
    XCTAssertEqual(
      who,
      Identity(
        subject: "user-1",
        email: "player@example.com"
      )
    )
    var single = good
    single["aud"] = "oaiapp_1"
    single["email"] = nil
    XCTAssertNil(
      try SignIn.identity(
        IDToken.make(single),
        client: "oaiapp_1",
        nonce: "n",
        now: testNow
      ).email
    )
  }

  /// Any other ID token is refused.
  func testIdentityRefused() {
    let good = IDToken.claims(
      nonce: "n", client: "oaiapp_1"
    )
    let changes: [(String, Any?)] = [
      ("iss", "https://example.com"),
      ("aud", ["other"]),
      ("exp", nil),
      ("nonce", "other"),
      ("sub", nil),
    ]
    var tokens = ["a.b", "a.*.c"]
    for (claim, value) in changes {
      var claims = good
      claims[claim] = value
      tokens.append(IDToken.make(claims))
    }
    tokens.append(
      "e30." + Data("[]".utf8).base64URL
        + ".s"
    )
    for token in tokens {
      XCTAssertThrowsError(
        try SignIn.identity(
          token,
          client: "oaiapp_1",
          nonce: "n",
          now: testNow
        )
      ) {
        XCTAssertEqual(
          $0 as? SignInError, .badToken
        )
      }
    }
  }

  /// A reply grants the scopes it names,
  /// or, naming none, what was asked.
  func testGrants() throws {
    let decode = { (json: String) in
      try SignIn.decoder.decode(
        TokenReply.self,
        from: Data(json.utf8)
      )
    }
    let named = try decode(
      #"{"access_token": "a", "#
        + #""expires_in": 60, "#
        + #""scope": "openid email"}"#
    )
    XCTAssertFalse(
      named.grants(SignIn.planScope)
    )
    XCTAssertTrue(named.grants("email"))
    let none = try decode(
      #"{"access_token": "a", "#
        + #""expires_in": 60}"#
    )
    XCTAssertTrue(
      none.grants(SignIn.planScope)
    )
  }
}
