@testable import OneVeryLastStory
import XCTest

/// ID token signatures, checked against
/// the keys OpenAI lists.
final class KeyTests: XCTestCase {
  /// The test key's listing, with `kid`
  /// and `modulus` swapped in if given.
  private func keys(
    kid: String = TestKey.kid,
    modulus: String? = nil
  ) throws -> KeySet {
    let key = TestKey.shared
    let json: [String: Any] = [
      "keys": [
        [
          "kty": "RSA",
          "kid": kid,
          "n": modulus ?? key.modulus,
          "e": key.exponent,
        ],
      ],
    ]
    return try JSONDecoder().decode(
      KeySet.self,
      from: Data(IDToken.text(json).utf8)
    )
  }

  private let claims = IDToken.claims(
    nonce: "n"
  )

  /// A token the listed key signed passes.
  func testSigned() throws {
    try SignIn.verify(
      IDToken.make(claims), keys: keys()
    )
    let listed = try JSONDecoder().decode(
      KeySet.self,
      from: Data(TestKey.shared.jwks.utf8)
    )
    XCTAssertNoThrow(
      try SignIn.verify(
        IDToken.make(claims), keys: listed
      )
    )
  }

  /// Anything else is refused.
  func testRefused() throws {
    let good = IDToken.make(claims)
    let parts = good.split(separator: ".")
      .map(String.init)
    let other = TestKey.shared
      .sign("other").base64URL
    let forged = parts[0] + "." + parts[1]
      + "." + other
    let cases: [(String, KeySet)] = [
      (good, try keys(kid: "other")),
      (good, try keys(modulus: "*")),
      (
        IDToken.make(claims, alg: "HS256"),
        try keys()
      ),
      ("a.b", try keys()),
      (forged, try keys()),
    ]
    for (token, listed) in cases {
      XCTAssertThrowsError(
        try SignIn.verify(
          token, keys: listed
        )
      ) {
        XCTAssertEqual(
          $0 as? SignInError, .badToken
        )
      }
    }
  }

  /// DER integers are positive and
  /// minimal; long lengths take more
  /// bytes.
  func testDER() {
    XCTAssertEqual(
      DER.integer(Data([0, 0])),
      Data([2, 1, 0])
    )
    XCTAssertEqual(
      DER.integer(Data([0, 0x80])),
      Data([2, 2, 0, 0x80])
    )
    XCTAssertEqual(
      DER.length(300), Data([0x82, 1, 0x2C])
    )
  }
}
