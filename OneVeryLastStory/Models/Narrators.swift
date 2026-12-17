import Foundation

/// Which narrator plays: the scripted
/// sample, or the live one on the user's
/// ChatGPT plan, behind a switch in
/// Settings that shows once signed in.
/// Whether this app's builds may use plan
/// usage is still the provider's to
/// confirm (roadmap, decision 2).
enum Narrators {
  /// The switch's key.
  static let liveKey = "liveNarrator"

  /// The narrator: live if `live` and
  /// `access` is still signed in (a sign-in
  /// that ended goes back to the sample).
  static func make(
    live: Bool,
    access: any ChatGPTAccess
  ) -> any Narrator {
    guard live, access.isSignedIn else {
      return ModelNarrator.sample()
    }
    return ModelNarrator(
      model: ChatGPTModel(
        access: access,
        transport: URLSession.shared
      )
    )
  }
}
