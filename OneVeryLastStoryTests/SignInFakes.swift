@testable import OneVeryLastStory
import Network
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
          client: client, nonce: nonce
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
        + #"api/accounts/oauth/revoke"}"#,
    ]
  )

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
/// them (unsigned here).
enum IDToken {
  /// Claims that check out.
  static func claims(
    client: String = "oaiapp_test",
    nonce: String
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

  /// A token carrying `claims`.
  static func make(
    _ claims: [String: Any]
  ) -> String {
    let body = Data(text(claims).utf8)
    return "e30." + body.base64URL + ".sig"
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

extension ChatGPTAccount {
  /// An account in memory, kept as `kept`,
  /// answered by `transport`.
  static func fake(
    _ kept: Credentials? = nil,
    _ transport: FakeTransport =
      FakeTransport([])
  ) -> ChatGPTAccount {
    let vault = kept.map(MemoryVault.init)
      ?? MemoryVault()
    return ChatGPTAccount(
      vault: vault,
      transport: transport,
      now: { testNow }
    )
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
      subject: "user-1",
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
/// address: sends a GET for `path` and
/// returns the answer's text.
func visit(_ path: String) async -> String {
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
  connection.send(
    content: Data(request.utf8),
    completion: .idempotent
  )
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
