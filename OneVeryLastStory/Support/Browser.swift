import AuthenticationServices
import SwiftUI

/// The browser sheet's choice of browser.
typealias BrowserSession =
  WebAuthenticationSession.BrowserSession

/// What Settings needs of the browser sheet
/// (`WebAuthenticationSession`), so tests
/// can fake it.
@MainActor
protocol Browser {
  /// Shows `url` until it sends the browser
  /// to `callbackURLScheme`, or it's closed.
  func authenticate(
    using url: URL,
    callbackURLScheme: String,
    preferredBrowserSession: BrowserSession?
  ) async throws -> URL
}

extension WebAuthenticationSession:
  Browser {}

extension ChatGPTLink {
  /// Shows ChatGPT's page in `browser`'s
  /// sheet, which shares Safari's sign-ins.
  static func browse(
    in browser: some Browser
  ) -> Browse {
    {
      _ = try await browser.authenticate(
        using: $0,
        callbackURLScheme: SignIn.scheme,
        preferredBrowserSession: .shared
      )
    }
  }
}
