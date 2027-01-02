import Foundation

/// What the screen says when a turn stops.
enum TurnProblem: Equatable {
  /// Something failed: try again. With
  /// the error's code, to report
  /// (`Diagnosis`).
  case failed(String)
  /// ChatGPT needs a sign-in.
  case signedOut
  /// ChatGPT turned this turn down for
  /// the signed-in account.
  case refused
  /// The ChatGPT plan's usage ran out.
  case usageLimit
  /// ChatGPT can't play turns right now.
  case unavailable
  /// The ChatGPT account can't be used.
  case notAllowed

  init(_ error: any Error) {
    switch error {
    case ChatGPTError.signedOut:
      self = .signedOut
    case ChatGPTError.refused:
      self = .refused
    case ChatGPTError.usageLimit:
      self = .usageLimit
    case ChatGPTError.unavailable:
      self = .unavailable
    case ChatGPTError.notAllowed:
      self = .notAllowed
    default:
      self = .failed(Diagnosis.code(error))
    }
  }

  /// The error's code, when nothing more
  /// is known about it.
  var detail: String? {
    if case .failed(let detail) = self {
      return detail
    }
    return nil
  }

  /// Whether the connection was lost, or
  /// nothing came over it: worth another
  /// try.
  var isLost: Bool {
    let codes: [URLError.Code] = [
      .networkConnectionLost, .timedOut,
      .notConnectedToInternet,
      .dataNotAllowed, .cannotFindHost,
      .cannotConnectToHost,
      .dnsLookupFailed,
    ]
    let errors: [any Error] =
      codes.map { URLError($0) }
      + [
        ChatGPTError.cutOff,
        CancellationError(),
      ]
    return errors.contains {
      detail == Diagnosis.code($0)
    }
  }

  /// What the screen shows.
  var message: String {
    switch self {
    case .failed:
      String(localized: """
        Couldn’t finish that turn. It’s \
        kept up to its last saved step, so \
        try again.
        """)
    case .signedOut:
      String(localized: """
        Your ChatGPT sign-in ended. Sign in \
        again under Settings, then try the \
        turn again.
        """)
    case .refused:
      String(localized: """
        ChatGPT turned this turn down for \
        your account. Try again, and if it \
        keeps happening, sign out and sign \
        in again under Settings.
        """)
    case .usageLimit:
      String(localized: """
        Your ChatGPT plan has no usage left \
        for this app for now. Check Usage \
        in ChatGPT’s settings, or try again \
        later.
        """)
    case .unavailable:
      String(localized: """
        ChatGPT can’t play this turn right \
        now. It’s kept up to its last saved \
        step, so try again in a little \
        while.
        """)
    case .notAllowed:
      String(localized: """
        Your ChatGPT account can’t be used \
        for this app. Check your plan, or \
        your workspace’s settings in \
        ChatGPT.
        """)
    }
  }
}
