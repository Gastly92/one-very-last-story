import Network
@testable import OneVeryLastStory
import Security
import XCTest

/// The moment tests treat as now.
let testNow = Date(
  timeIntervalSince1970: 1_000_000
)

extension Reply {
  /// The token endpoint's answer, its ID
  /// token for `client` and `nonce`.
  static func tokens(
    nonce: String,
    client: String = "oaiapp_test",
    refresh: String? = "refresh",
    scope: String? = SignIn.scope,
    withID: Bool = true
  ) -> Self {
    var json: [String: Any] = [
      "access_token": "access",
      "token_type": "Bearer",
      "expires_in": 3600,
    ]
    json["refresh_token"] = refresh
    json["scope"] = scope
    if withID {
      json["id_token"] = IDToken.make(
        IDToken.claims(
          nonce: nonce, client: client
        )
      )
    }
    return Self(lines: [IDToken.text(json)])
  }

  /// A refreshed token, rotated if
  /// `refresh` is given.
  static func refreshed(
    _ refresh: String? = nil
  ) -> Self {
    var json: [String: Any] = [
      "access_token": "new access",
      "expires_in": 3600,
    ]
    json["refresh_token"] = refresh
    return Self(lines: [IDToken.text(json)])
  }

  /// The discovery document.
  static let discovery = Self(
    lines: [
      #"{"revocation_endpoint": "#
        + #""https://auth.openai.com/"#
        + #"api/accounts/oauth/revoke", "#
        + #""jwks_uri": "#
        + #""https://auth.openai.com/"#
        + #".well-known/jwks.json"}"#,
    ]
  )

  /// The signing keys: the test key.
  static var keys: Self {
    Self(lines: [TestKey.shared.jwks])
  }

  /// A token endpoint error, by `code`.
  static func oauth(
    _ status: Int,
    _ code: String
  ) -> Self {
    Self(
      status: status,
      lines: [#"{"error": "\#(code)"}"#]
    )
  }
}

/// ID tokens, as the token endpoint sends
/// them (signed with the test key).
enum IDToken {
  /// Claims that check out.
  static func claims(
    nonce: String,
    client: String = "oaiapp_test"
  ) -> [String: Any] {
    [
      "iss": SignIn.issuer,
      "aud": [client],
      "exp": testNow.timeIntervalSince1970
        + 3600,
      "nonce": nonce,
      "sub": "user-1",
      "email": "player@example.com",
    ]
  }

  /// A token carrying `claims`, signed
  /// with `alg` by the test key.
  static func make(
    _ claims: [String: Any],
    alg: String = "RS256"
  ) -> String {
    let header = text(
      ["alg": alg, "kid": TestKey.kid]
    )
    let signed = Data(header.utf8)
      .base64URL + "."
      + Data(text(claims).utf8).base64URL
    let signature = TestKey.shared
      .sign(signed)
    return signed + "."
      + signature.base64URL
  }

  /// `json` as text.
  static func text(
    _ json: [String: Any]
  ) -> String {
    let data = try? JSONSerialization.data(
      withJSONObject: json
    )
    return String(
      bytes: data ?? Data(), encoding: .utf8
    ) ?? ""
  }
}

/// The key test ID tokens are signed with,
/// made once a run.
struct TestKey: Sendable {
  static let kid = "test-key"
  static let shared = Self()

  /// The private key, as PKCS #1 bytes.
  private let secret: Data
  /// The public half's JWK parts.
  let modulus: String
  let exponent: String

  private init() {
    let about: [String: Any] = [
      kSecAttrKeyType as String:
        kSecAttrKeyTypeRSA,
      kSecAttrKeySizeInBits as String:
        2048,
    ]
    let made = SecKeyCreateRandomKey(
      about as CFDictionary, nil
    )
    secret = made.flatMap {
      SecKeyCopyExternalRepresentation(
        $0, nil
      ) as Data?
    } ?? Data()
    let half = made.flatMap(
      SecKeyCopyPublicKey
    )
    let der = half.flatMap {
      SecKeyCopyExternalRepresentation(
        $0, nil
      ) as Data?
    }
    let parts = Self.integers(
      [UInt8](der ?? Data())
    )
    modulus = Data(
      (parts.first ?? []).drop { $0 == 0 }
    ).base64URL
    exponent = Data(parts.last ?? [])
      .base64URL
  }

  /// The JWKS listing this key.
  var jwks: String {
    IDToken.text(
      [
        "keys": [
          [
            "kty": "RSA",
            "kid": Self.kid,
            "alg": "RS256",
            "use": "sig",
            "n": modulus,
            "e": exponent,
          ],
        ],
      ]
    )
  }

  /// `text`'s RS256 signature.
  func sign(_ text: String) -> Data {
    let about: [String: Any] = [
      kSecAttrKeyType as String:
        kSecAttrKeyTypeRSA,
      kSecAttrKeyClass as String:
        kSecAttrKeyClassPrivate,
    ]
    let key = SecKeyCreateWithData(
      secret as CFData,
      about as CFDictionary,
      nil
    )
    guard let key else {
      return Data()
    }
    let signature = SecKeyCreateSignature(
      key,
      .rsaSignatureMessagePKCS1v15SHA256,
      Data(text.utf8) as CFData,
      nil
    )
    return signature as Data? ?? Data()
  }

  /// The INTEGERs in PKCS #1 `der` (the
  /// SEQUENCE around them is stepped
  /// into).
  static func integers(
    _ der: [UInt8]
  ) -> [[UInt8]] {
    var found: [[UInt8]] = []
    var index = 0
    while index + 1 < der.count {
      let tag = der[index]
      var size = Int(der[index + 1])
      index += 2
      if size >= 0x80 {
        let count = size & 0x7F
        size = der[index..<index + count]
          .reduce(0) { $0 << 8 | Int($1) }
        index += count
      }
      guard tag != 0x30 else {
        continue
      }
      found.append(
        Array(der[index..<index + size])
      )
      index += size
    }
    return found
  }
}

extension ChatGPTAccount {
  /// An account in memory, kept as `kept`,
  /// answered by `transport`.
  static func fake(
    _ kept: Credentials? = nil,
    _ transport: any Transport =
      FakeTransport([])
  ) -> ChatGPTAccount {
    let vault = kept.map(MemoryVault.init)
      ?? MemoryVault()
    return ChatGPTAccount(
      vault: vault,
      transport: transport
    ) { testNow }
  }
}

extension Session {
  /// A signed-in session, good until
  /// `expiry`.
  static func sample(
    expiry: Date = testNow
      .addingTimeInterval(3600)
  ) -> Self {
    Session(
      client: "oaiapp_test",
      access: "access",
      refresh: "refresh",
      expiry: expiry,
      email: "player@example.com"
    )
  }
}

extension Credentials {
  /// Signed in with `session`.
  static func signedIn(
    _ session: Session = .sample()
  ) -> Self {
    Credentials(
      host: "host",
      client: "oaiapp_test",
      session: session
    )
  }
}

/// A browser's visit to the phone's own
/// address: sends a GET for `path` (cut
/// into two sends at `cut`, a moment
/// apart, if given) and returns the
/// answer's text.
func visit(
  _ path: String,
  cut: Int? = nil
) async -> String {
  let connection = NWConnection(
    host: "127.0.0.1",
    port: NWEndpoint.Port(
      integerLiteral: SignIn.port
    ),
    using: .tcp
  )
  connection.start(queue: .global())
  let request = "GET \(path) HTTP/1.1\r\n"
    + "Host: 127.0.0.1\r\n\r\n"
  let pieces = cut.map {
    [
      String(request.prefix($0)),
      String(request.dropFirst($0)),
    ]
  } ?? [request]
  for piece in pieces {
    if piece != pieces.first {
      try? await Task.sleep(
        for: .milliseconds(300)
      )
    }
    connection.send(
      content: Data(piece.utf8),
      completion: .idempotent
    )
  }
  return await withCheckedContinuation {
    let done = $0
    connection.receive(
      minimumIncompleteLength: 1,
      maximumLength: 65_536
    ) { data, _, _, _ in
      connection.cancel()
      let text = String(
        bytes: data ?? Data(),
        encoding: .utf8
      )
      done.resume(returning: text ?? "")
    }
  }
}

/// The query of `url`, by name.
func query(_ url: URL) -> [String: String] {
  let parts = URLComponents(
    url: url, resolvingAgainstBaseURL: false
  )
  var found: [String: String] = [:]
  for item in parts?.queryItems ?? [] {
    found[item.name] = item.value
  }
  return found
}
