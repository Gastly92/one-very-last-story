import CryptoKit
import Foundation

/// Sign in with ChatGPT for plan use (see
/// docs/PLAN.md). The browser signs in on
/// ChatGPT's page, which sends it back to
/// the phone's own address, where
/// `Loopback` takes the answer: plan use
/// registers apps with a loopback address.
enum SignIn {
  /// Where ChatGPT signs people in.
  static let auth = "https://auth.openai.com/"
  /// Who issues the sign-in's tokens.
  static let issuer =
    "https://auth.openai.com"
  /// The port the phone takes the answer
  /// on.
  static let port: UInt16 = 1455
  /// The answer's path.
  static let path = "/auth/callback"
  /// The phone's own address.
  static let home = "http://127.0.0.1:1455"
  /// Where the sign-in sends the browser.
  static let redirect = home + path
  /// The browser sheet's own scheme, which
  /// nothing opens: the answer comes back
  /// on `redirect` instead.
  static let scheme = "oneverylaststory"
  /// The client ID of a first sign-in,
  /// which registers the app. Later ones
  /// use the ID ChatGPT issued.
  static let register =
    "dynamic_agent_client"
  /// The app's name, for ChatGPT's page.
  static let name = "One Very Last Story"
  /// What the tokens are for.
  static let resource =
    "https://api.openai.com/v1"
  /// The scope that grants plan use.
  static let planScope =
    "chatgpt.tokens.use.direct"
  /// Every scope plan use asks for.
  static let scope = [
    "openid", "profile", "email",
    "offline_access", "resource.invoke",
    planScope,
  ]
  .joined(separator: " ")
}

/// Why signing in failed.
enum SignInError: Error, Equatable {
  /// The user said no on ChatGPT's page.
  case declined
  /// The answer isn't this attempt's.
  case badState
  /// A first sign-in came back without
  /// the client ID ChatGPT issued.
  case unregistered
  /// The answer names another client.
  case badClient
  /// The sign-in didn't grant plan use.
  case notAllowed
  /// The ID token doesn't check out.
  case badToken
  /// The tokens are gone: sign in again.
  case expired
  /// Anything else, by its code.
  case failed(String)
}

/// The code a sign-in's answer brings, and
/// the client it's for.
struct Grant: Equatable, Sendable {
  let code: String
  let client: String
}

/// One try at signing in: its PKCE
/// verifier, and the state and nonce that
/// tie the answer to it.
struct Attempt: Equatable, Sendable {
  /// The ID ChatGPT issued; `nil` when this
  /// sign-in registers the app.
  let client: String?
  /// This install's ID, kept for good.
  let host: String
  let verifier: String
  let state: String
  let nonce: String

  init(
    client: String?,
    host: String,
    verifier: String = Self.random(),
    state: String = Self.random(),
    nonce: String = Self.random()
  ) {
    self.client = client
    self.host = host
    self.verifier = verifier
    self.state = state
    self.nonce = nonce
  }

  /// 32 random bytes, as base64url.
  static func random() -> String {
    let bytes = (0..<32).map { _ in
      UInt8.random(in: .min ... .max)
    }
    return Data(bytes).base64URL
  }

  /// The verifier's S256 challenge.
  var challenge: String {
    let hash = SHA256.hash(
      data: Data(verifier.utf8)
    )
    return Data(hash).base64URL
  }

  /// ChatGPT's sign-in page for this try.
  func page() throws -> URL {
    let page = try ChatGPT.url(
      SignIn.auth + "api/accounts/authorize"
    )
    let id = client ?? SignIn.register
    var items = [
      item("client_id", id),
      item("ext_agent_host_id", host),
      item("response_type", "code"),
      item("redirect_uri", SignIn.redirect),
      item("scope", SignIn.scope),
      item("resource", SignIn.resource),
      item("state", state),
      item("nonce", nonce),
      item("code_challenge", challenge),
      item("code_challenge_method", "S256"),
    ]
    if client == nil {
      items.append(
        item("agent_name_hint", SignIn.name)
      )
    }
    return page.appending(queryItems: items)
  }

  private func item(
    _ name: String,
    _ value: String
  ) -> URLQueryItem {
    URLQueryItem(name: name, value: value)
  }

  /// The grant in the sign-in's answer, the
  /// address the browser came back to.
  func grant(from url: URL) throws -> Grant {
    let parts = URLComponents(
      url: url,
      resolvingAgainstBaseURL: false
    )
    var query: [String: String] = [:]
    for item in parts?.queryItems ?? [] {
      query[item.name] = item.value
    }
    if let error = query["error"] {
      throw error == "access_denied"
        ? SignInError.declined
        : SignInError.failed(error)
    }
    guard query["state"] == state else {
      throw SignInError.badState
    }
    guard let code = query["code"] else {
      throw SignInError.failed("no_code")
    }
    let issued = query["client_id"]
    guard let id = client ?? issued else {
      throw SignInError.unregistered
    }
    guard issued == nil || issued == id
    else {
      throw SignInError.badClient
    }
    return Grant(code: code, client: id)
  }
}

extension Data {
  /// Base64url, without padding.
  var base64URL: String {
    base64EncodedString()
      .swapping("+", for: "-")
      .swapping("/", for: "_")
      .swapping("=", for: "")
  }

  /// The bytes in base64url `text`, if it
  /// is that.
  init?(base64URL text: String) {
    let plain = text
      .swapping("-", for: "+")
      .swapping("_", for: "/")
    let pad = (4 - plain.count % 4) % 4
    self.init(
      base64Encoded: plain
        + String(repeating: "=", count: pad)
    )
  }
}

private extension String {
  /// This, with each `old` made `new`.
  func swapping(
    _ old: String,
    for new: String
  ) -> String {
    replacingOccurrences(of: old, with: new)
  }
}
