import Foundation

/// A short code for an error, to show and
/// report. Each is spelled out here:
/// nothing an error carries or describes
/// itself with is shown (a name from the
/// story, an address), except a
/// response's status number and the
/// provider codes listed.
enum Diagnosis {
  /// For an error this doesn't know.
  static let unknown = "unknown"
  /// For a try given up on: nothing came of
  /// it (`LiveTurn`).
  static let stalled = "stalled"

  /// The provider's error codes that show.
  static let provider: Set<String> = [
    "context_length_exceeded",
    "invalid_prompt",
    "invalid_request_error",
    "model_not_found",
    "rate_limit_exceeded",
    "server_error",
    // What refuses image generation.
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
    case is CancellationError,
      URLError.cancelled:
      stalled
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
    case .lastLayer:
      "LedgerError.lastLayer"
    case .stranger:
      "LedgerError.stranger"
    case .notSomeone:
      "LedgerError.notSomeone"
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

  /// A status shows its number (it's the
  /// response's own). A failure's code is
  /// whatever was sent, so it shows only
  /// if listed in `provider`; any other
  /// shows the response's status in its
  /// place (0: the stream failed). The
  /// other cases carry nothing.
  private static func chatGPT(
    _ error: ChatGPTError
  ) -> String {
    switch error {
    case .status(let status):
      "ChatGPTError.status.\(status)"
    case let .failed(code, status):
      provider.contains(code)
        ? "ChatGPTError.failed.\(code)"
        : "ChatGPTError.failed.\(status)"
    default:
      "ChatGPTError.\(error)"
    }
  }
}
