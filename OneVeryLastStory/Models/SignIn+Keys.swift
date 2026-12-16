import Foundation
import Security

/// Checks an ID token's signature against
/// OpenAI's published keys (JWKS).
extension SignIn {
  /// Throws unless `token` is signed with
  /// RS256 by one of `keys`.
  static func verify(
    _ token: String,
    keys: KeySet
  ) throws {
    let parts = token.split(
      separator: ".",
      omittingEmptySubsequences: false
    )
    .map(String.init)
    let header = parts.count == 3
      ? Data(base64URL: parts[0]) : nil
    let signature = parts.count == 3
      ? Data(base64URL: parts[2]) : nil
    let about = try? JSONDecoder().decode(
      TokenHeader.self,
      from: header ?? Data()
    )
    let key = keys.keys.first {
      $0.kid == about?.kid
    }
    let signed = Data(
      parts.prefix(2)
        .joined(separator: ".").utf8
    )
    guard about?.alg == "RS256",
      let signature,
      let signer = key?.secKey(),
      SecKeyVerifySignature(
        signer,
        .rsaSignatureMessagePKCS1v15SHA256,
        signed as CFData,
        signature as CFData,
        nil
      )
    else {
      throw SignInError.badToken
    }
  }
}

/// OpenAI's signing keys.
struct KeySet: Decodable, Sendable {
  let keys: [Key]

  /// One RSA public key, as a JWK.
  struct Key: Decodable, Sendable {
    let kid: String?
    let modulus: String
    let exponent: String

    private enum CodingKeys: String,
      CodingKey {
      case kid
      case modulus = "n"
      case exponent = "e"
    }

    /// The key, for the Security framework.
    func secKey() -> SecKey? {
      let big = Data(base64URL: modulus)
      let small = Data(base64URL: exponent)
      guard let big, let small else {
        return nil
      }
      let der = DER.sequence(
        DER.integer(big) + DER.integer(small)
      )
      let about: [String: Any] = [
        kSecAttrKeyType as String:
          kSecAttrKeyTypeRSA,
        kSecAttrKeyClass as String:
          kSecAttrKeyClassPublic,
      ]
      return SecKeyCreateWithData(
        der as CFData,
        about as CFDictionary,
        nil
      )
    }
  }
}

/// A JWT's header: how it's signed.
private struct TokenHeader: Decodable {
  let alg: String
  let kid: String?
}

/// Just enough DER for an RSA public key
/// (PKCS #1).
enum DER {
  /// A SEQUENCE of `content`.
  static func sequence(_ content: Data)
    -> Data {
    Data([0x30]) + length(content.count)
      + content
  }

  /// An INTEGER of unsigned big-endian
  /// `bytes`.
  static func integer(_ bytes: Data)
    -> Data {
    let trimmed = bytes.drop { $0 == 0 }
    // A leading 0 keeps it positive (and
    // stands for zero itself).
    let pad = trimmed.first.map {
      $0 >= 0x80
    } ?? true
    let value = (pad ? Data([0]) : Data())
      + trimmed
    return Data([0x02]) + length(value.count)
      + value
  }

  /// A DER length.
  static func length(_ count: Int) -> Data {
    let bytes = withUnsafeBytes(
      of: UInt32(count).bigEndian,
      Array.init
    )
    .drop { $0 == 0 }
    return count < 0x80
      ? Data([UInt8(count)])
      : Data([0x80 | UInt8(bytes.count)])
        + bytes
  }
}
