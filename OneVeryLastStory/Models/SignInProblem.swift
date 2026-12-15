import AuthenticationServices
import Foundation

/// What Settings says when signing in or
/// out didn't go as planned.
enum SignInProblem: Equatable {
  /// Signing in failed: try again.
  case failed
  /// The sign-in didn't grant plan use.
  case notAllowed
  /// Signed out on the phone, but ChatGPT
  /// didn't confirm it revoked the tokens.
  case unconfirmed

  /// The problem `error` means; `nil` when
  /// the user closed the page or said no.
  init?(_ error: any Error) {
    let browser = error
      as? ASWebAuthenticationSessionError
    let closed =
      browser?.code == .canceledLogin
      || error is CancellationError
      || error as? SignInError == .declined
    guard !closed else {
      return nil
    }
    let refused = error as? SignInError
      == .notAllowed
    self = refused ? .notAllowed : .failed
  }

  /// What Settings shows.
  var message: String {
    switch self {
    case .failed:
      String(localized: """
        Couldn’t sign in with ChatGPT. Try \
        again.
        """)
    case .notAllowed:
      String(localized: """
        Your ChatGPT account didn’t allow \
        plan use for this app, so you’re \
        not signed in.
        """)
    case .unconfirmed:
      String(localized: """
        Signed out on this iPhone, but \
        ChatGPT didn’t confirm it. You can \
        also disconnect the app in \
        ChatGPT’s settings.
        """)
    }
  }
}
