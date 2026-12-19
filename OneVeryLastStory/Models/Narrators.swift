import Foundation

/// Who plays turns: ChatGPT on the user's
/// plan, once they've signed in under
/// Settings, both narrating and reviewing
/// each turn. Signed out, a campaign asks
/// them to sign in instead. UI and
/// snapshot tests play the scripted sample
/// and its reviewer, so they never reach
/// ChatGPT. Whether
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

  /// Set once an adventure has told the
  /// player that ChatGPT plays turns on
  /// their plan (`PlanNotice`).
  static let noticeKey = "chatGPTNotice"

  /// 0.5.2's Live narrator switch. On, the
  /// player had already agreed to plan
  /// use, so the notice isn't shown again.
  static let liveKey = "liveNarrator"

  /// Whether turns can be played: signed
  /// in, or the sample in tests.
  static func canPlay(
    access: any ChatGPTAccess,
    defaults: UserDefaults
  ) -> Bool {
    defaults.bool(forKey: sampleKey)
      || access.isSignedIn
  }

  /// Whether an adventure tells the player,
  /// before ChatGPT plays a turn, that it
  /// plays on their plan: signed in, not
  /// told yet, and never agreed through
  /// 0.5.2's switch (an upgrade with it
  /// off, or its question cancelled). The
  /// sample in tests needs no notice.
  static func needsNotice(
    access: any ChatGPTAccess,
    defaults: UserDefaults
  ) -> Bool {
    access.isSignedIn
      && !defaults.bool(forKey: sampleKey)
      && !defaults.bool(forKey: noticeKey)
      && !defaults.bool(forKey: liveKey)
  }

  /// The reviewer: ChatGPT with the picked
  /// model, reading each turn for what it
  /// changed, or the sample's in tests.
  static func reviewer(
    access: any ChatGPTAccess,
    defaults: UserDefaults
  ) -> any Reviewer {
    if defaults.bool(forKey: sampleKey) {
      return SampleReviewer()
    }
    return ChatGPTReviewer(
      access: access,
      transport: URLSession.shared,
      preferred: defaults.string(
        forKey: modelKey
      )
    )
  }

  /// The writer of new adventures: ChatGPT
  /// with the picked model, or the
  /// sample's in tests.
  static func writer(
    access: any ChatGPTAccess,
    defaults: UserDefaults
  ) -> any Writer {
    if defaults.bool(forKey: sampleKey) {
      return SampleWriter()
    }
    return ChatGPTWriter(
      access: access,
      transport: URLSession.shared,
      preferred: defaults.string(
        forKey: modelKey
      )
    )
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
