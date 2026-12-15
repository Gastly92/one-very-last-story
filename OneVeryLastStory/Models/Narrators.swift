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

  /// The narrator, live if `live`, on
  /// `access`'s account.
  static func make(
    live: Bool,
    access: any ChatGPTAccess
  ) -> any Narrator {
    guard live else {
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
