import Foundation
import os

/// What the phone keeps for ChatGPT, in the
/// Keychain. The install's ID and the
/// client ID ChatGPT issued stay after a
/// sign-out, as plan use asks.
struct Credentials: Codable, Equatable,
  Sendable {
  /// This install's ID.
  var host: String
  /// The client ID ChatGPT issued at the
  /// first sign-in.
  var client: String?
  /// The signed-in account, if any.
  var session: Session?
}

/// An install's ID, `ext_agent_host_id`,
/// in a form plan use takes: a UUIDv4 as
/// `urn:uuid:` and its lowercase hyphenated
/// string. A bare UUID is refused.
enum HostID {
  static let prefix = "urn:uuid:"

  /// A new install's ID.
  static func make() -> String {
    prefix + UUID().uuidString.lowercased()
  }

  /// `host` in that form if it is a bare
  /// UUID, as 0.5.1 kept it; otherwise
  /// `host` as it is.
  static func fixed(_ host: String)
    -> String {
    guard UUID(uuidString: host) != nil
    else {
      return host
    }
    return prefix + host.lowercased()
  }
}

/// A signed-in account's tokens.
struct Session: Codable, Equatable,
  Sendable {
  var client: String
  var access: String
  var refresh: String
  var expiry: Date
  var email: String?

  /// Who's signed in, as Settings names
  /// them.
  var name: String {
    email ?? String(
      localized: "your ChatGPT account"
    )
  }
}

/// Where credentials are kept: the Keychain
/// in the app, memory in tests.
protocol Vault: Sendable {
  func read() -> Data?
  /// Keeps `data`, or forgets it if `nil`.
  func write(_ data: Data?)
}

/// The Keychain, under one item.
struct Keychain: Vault {
  let service: String

  private var item: [String: Any] {
    [
      kSecClass as String:
        kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: "chatgpt",
    ]
  }

  func read() -> Data? {
    var query = item
    query[kSecReturnData as String] = true
    var found: CFTypeRef?
    SecItemCopyMatching(
      query as CFDictionary, &found
    )
    return found as? Data
  }

  func write(_ data: Data?) {
    save(data)
  }

  /// Keeps `data`, or forgets it if `nil`:
  /// what the Keychain answered.
  @discardableResult
  func save(_ data: Data?) -> OSStatus {
    let gone = SecItemDelete(
      item as CFDictionary
    )
    guard let data else {
      return gone
    }
    var added = item
    added[kSecValueData as String] = data
    return SecItemAdd(
      added as CFDictionary, nil
    )
  }
}

/// Credentials kept in memory: UI and
/// snapshot tests, and unit tests.
final class MemoryVault: Vault {
  private let data:
    OSAllocatedUnfairLock<Data?>

  init(_ data: Data? = nil) {
    self.data = OSAllocatedUnfairLock(
      initialState: data
    )
  }

  /// A vault holding `credentials`.
  convenience init(
    _ credentials: Credentials
  ) {
    self.init(
      try? JSONEncoder().encode(credentials)
    )
  }

  func read() -> Data? {
    data.withLock { $0 }
  }

  func write(_ data: Data?) {
    self.data.withLock { $0 = data }
  }
}
