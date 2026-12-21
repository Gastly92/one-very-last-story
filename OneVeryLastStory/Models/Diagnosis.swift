import Foundation

/// A short code for an error, to show and
/// report: its type and its case, never
/// what the case carries (a name from the
/// story, an address).
enum Diagnosis {
  static func code(
    _ error: any Error
  ) -> String {
    let kind = "\(type(of: error))"
    switch error {
    case ChatGPTError.failed(let code):
      // The provider's own error code.
      return "\(kind).failed.\(word(code))"
    case let error as URLError:
      // Its type reads as NSError here.
      let code = error.code.rawValue
      return "URLError.\(code)"
    default:
      let text = String(describing: error)
      return "\(kind).\(word(text))"
    }
  }

  /// The start of `text`, up to anything
  /// but a letter, a digit or an
  /// underscore.
  private static func word(
    _ text: String
  ) -> String {
    let start = text.prefix {
      $0.isLetter || $0.isNumber || $0 == "_"
    }
    return String(start.prefix(60))
  }
}
