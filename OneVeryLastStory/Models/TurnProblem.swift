import Foundation

/// What the screen says when a turn stops.
enum TurnProblem: Equatable {
  /// Something failed: try again.
  case failed
  /// The narrator and the reviewer still
  /// disagree about what changed.
  case disputed
  /// The live narrator needs a sign-in.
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
    case TurnError.disputed:
      self = .disputed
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
      self = .failed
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
    case .disputed:
      String(localized: """
        The story and the inventory check \
        don’t agree on what changed, so \
        nothing was saved. Try again, or \
        come back to it later.
        """)
    case .signedOut:
      String(localized: """
        The live narrator needs you to sign \
        in with ChatGPT again. Sign in \
        under Settings, then try the turn \
        again.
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
