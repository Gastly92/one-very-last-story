import Foundation

/// The sign-in's token requests: trading
/// the code for tokens, refreshing them,
/// and revoking them at sign-out.
extension SignIn {
  /// The token endpoint's path.
  static let tokens =
    "api/accounts/oauth/token"
  /// Where ChatGPT lists its endpoints.
  static let discovery =
    ".well-known/openid-configuration"

  /// Error codes that mean the refresh
  /// token is gone for good.
  static let ended: Set<String> = [
    "invalid_grant",
    "invalid_refresh_token",
    "token_expired",
    "refresh_token_expired",
    "refresh_token_invalidated",
    "refresh_token_reused",
  ]

  /// Reads the token endpoint's answers.
  static let decoder = {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy =
      .convertFromSnakeCase
    return decoder
  }()

  /// Trades `grant` for tokens.
  static func exchange(
    _ grant: Grant,
    _ attempt: Attempt
  ) throws -> URLRequest {
    try form(
      ChatGPT.url(auth + tokens),
      [
        ("grant_type", "authorization_code"),
        ("client_id", grant.client),
        ("code", grant.code),
        ("code_verifier", attempt.verifier),
        ("redirect_uri", redirect),
        ("resource", resource),
      ]
    )
  }

  /// Trades the `refresh` token for new
  /// tokens.
  static func refresh(
    _ refresh: String,
    client: String
  ) throws -> URLRequest {
    try form(
      ChatGPT.url(auth + tokens),
      [
        ("grant_type", "refresh_token"),
        ("client_id", client),
        ("refresh_token", refresh),
        ("resource", resource),
      ]
    )
  }

  /// Revokes the `refresh` token at `url`.
  static func revoke(
    _ refresh: String,
    client: String,
    at url: URL
  ) -> URLRequest {
    form(
      url,
      [
        ("token", refresh),
        ("token_type_hint", "refresh_token"),
        ("client_id", client),
      ]
    )
  }

  /// A form POST of `fields` to `url`.
  static func form(
    _ url: URL,
    _ fields: [(String, String)]
  ) -> URLRequest {
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue(
      "application/x-www-form-urlencoded",
      forHTTPHeaderField: "Content-Type"
    )
    let body = fields.map {
      escape($0) + "=" + escape($1)
    }
    request.httpBody = Data(
      body.joined(separator: "&").utf8
    )
    return request
  }

  /// Bytes a form value keeps as they are.
  private static let plain: Set<UInt8> = {
    let small = "abcdefghijklmnopqrstuvwxyz"
    let kept = small + small.uppercased()
      + "0123456789-._~"
    return Set(kept.utf8)
  }()

  /// `text`, percent-encoded for a form.
  static func escape(
    _ text: String
  ) -> String {
    text.utf8.map { byte in
      plain.contains(byte)
        ? String(UnicodeScalar(byte))
        : String(format: "%%%02X", byte)
    }
    .joined()
  }

  /// The error in the token endpoint's
  /// failed answer.
  static func failure(
    status: Int,
    body: String
  ) -> SignInError {
    let reply = try? JSONDecoder().decode(
      Failure.self, from: Data(body.utf8)
    )
    let code = reply?.error ?? "\(status)"
    return ended.contains(code)
      ? .expired : .failed(code)
  }

  /// Who the ID token names, once it checks
  /// out for `client` and `nonce`. Its
  /// signature isn't checked: it came
  /// straight from the token endpoint over
  /// TLS, which OpenID Connect accepts in
  /// its place.
  static func identity(
    _ token: String,
    client: String,
    nonce: String,
    now: Date
  ) throws -> Identity {
    let parts = token.split(separator: ".")
    let data = parts.count == 3
      ? Data(base64URL: String(parts[1]))
      : nil
    guard let data,
      let json = try? JSONSerialization
        .jsonObject(with: data),
      let claims = json as? [String: Any]
    else {
      throw SignInError.badToken
    }
    let one = claims["aud"] as? String
    let audience = claims["aud"] as? [String]
      ?? [one].compactMap(\.self)
    let expiry = claims["exp"] as? Double
      ?? 0
    guard claims["iss"] as? String == issuer,
      audience.contains(client),
      expiry > now.timeIntervalSince1970,
      claims["nonce"] as? String == nonce,
      let subject = claims["sub"] as? String
    else {
      throw SignInError.badToken
    }
    return Identity(
      subject: subject,
      email: claims["email"] as? String
    )
  }
}

/// The token endpoint's answer.
struct TokenReply: Decodable {
  let accessToken: String
  let refreshToken: String?
  let idToken: String?
  let expiresIn: Double
  let scope: String?

  /// Whether it grants `scope` (an answer
  /// that names none grants what was asked).
  func grants(_ wanted: String) -> Bool {
    let granted = scope?
      .split(separator: " ")
      .map(String.init)
    return granted?.contains(wanted) ?? true
  }
}

/// Who signed in.
struct Identity: Equatable, Sendable {
  let subject: String
  let email: String?
}

/// Where ChatGPT revokes tokens.
struct Discovery: Decodable {
  let revocationEndpoint: URL
}

/// A failed token answer's body.
private struct Failure: Decodable {
  let error: String?
}
