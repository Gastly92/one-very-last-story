import Foundation

/// A short code for an error, to show and
/// report. Each is spelled out here:
/// nothing an error carries or describes
/// itself with is shown (a name from the
/// story, an address), except a status
/// number and the provider codes listed.
enum Diagnosis {
  /// For an error this doesn't know.
  static let unknown = "unknown"

  /// The provider's error codes that show.
  static let provider: Set<String> = [
    "context_length_exceeded",
    "invalid_prompt",
    "invalid_request_error",
    "model_not_found",
    "rate_limit_exceeded",
    "server_error",
    // What refused Look around.
    "subscription_sharing_"
      + "unsupported_capability",
  ]

  static func code(
    _ error: any Error
  ) -> String {
    switch error {
    case let error as LedgerError:
      ledger(error)
    case let error as ToolError:
      tool(error)
    case let error as TurnError:
      // Its cases carry nothing.
      "TurnError.\(error)"
    case let error as ChatGPTError:
      chatGPT(error)
    case is ReviewError:
      "ReviewError.noCall"
    case let error as URLError:
      "URLError.\(error.code.rawValue)"
    case is DecodingError:
      "DecodingError"
    default:
      unknown
    }
  }

  private static func ledger(
    _ error: LedgerError
  ) -> String {
    switch error {
    case .notPositive:
      "LedgerError.notPositive"
    case .missing:
      "LedgerError.missing"
    case .tooMany:
      "LedgerError.tooMany"
    }
  }

  private static func tool(
    _ error: ToolError
  ) -> String {
    switch error {
    case .unknown:
      "ToolError.unknown"
    case .invalid:
      "ToolError.invalid"
    }
  }

  /// A failure shows its code only if
  /// it's a status number or listed in
  /// `provider`; the other cases carry
  /// nothing.
  private static func chatGPT(
    _ error: ChatGPTError
  ) -> String {
    guard case .failed(let code) = error
    else {
      return "ChatGPTError.\(error)"
    }
    let shown = Int(code) != nil
      || provider.contains(code)
    return shown
      ? "ChatGPTError.failed.\(code)"
      : "ChatGPTError.failed"
  }
}
