import Foundation

/// Who plays turns: ChatGPT on the user's
/// plan, once they've signed in under
/// Settings. Signed out, a campaign asks
/// them to sign in instead. UI and
/// snapshot tests play the scripted sample,
/// so they never reach ChatGPT. Whether
/// this app's builds may use plan usage is
/// still the provider's to confirm
/// (roadmap, decision 2).
enum Narrators {
  /// The slug of the model picked in
  /// Settings.
  static let modelKey = "chatGPTModel"

  /// Set only by UI and snapshot tests
  /// (`ScreenID.prepare`): play the
  /// scripted sample.
  static let sampleKey = "sampleNarrator"

  /// Whether turns can be played: signed
  /// in, or the sample in tests.
  static func canPlay(
    access: any ChatGPTAccess,
    defaults: UserDefaults
  ) -> Bool {
    defaults.bool(forKey: sampleKey)
      || access.isSignedIn
  }

  /// The narrator: ChatGPT with the picked
  /// model, or the sample in tests. A turn
  /// played signed out stops and asks to
  /// sign in again.
  static func make(
    access: any ChatGPTAccess,
    defaults: UserDefaults
  ) -> any Narrator {
    if defaults.bool(forKey: sampleKey) {
      return ModelNarrator.sample()
    }
    return ModelNarrator(
      model: ChatGPTModel(
        access: access,
        transport: URLSession.shared,
        preferred: defaults.string(
          forKey: modelKey
        )
      )
    )
  }
}
