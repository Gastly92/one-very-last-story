import Foundation

/// Which narrator plays: the scripted
/// sample, or the live one on the user's
/// ChatGPT plan. The live one stays behind
/// a switch, off, until sign-in lands and
/// the provider confirms this app may use
/// plan usage (roadmap PR 5b).
enum Narrators {
  /// The switch's key. Nothing in the app
  /// turns it on yet.
  static let liveKey = "liveNarrator"

  /// The narrator, live if `live`.
  static func make(
    live: Bool
  ) -> any Narrator {
    guard live else {
      return ModelNarrator.sample()
    }
    return ModelNarrator(
      model: ChatGPTModel(
        access: NoAccess(),
        transport: URLSession.shared
      )
    )
  }
}
