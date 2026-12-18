import Foundation

/// What each screen state needs before it's
/// shown, for UI and snapshot tests.
extension ScreenID {
  /// Screens shown with the seeded
  /// campaign; the rest show an empty app.
  var isSeeded: Bool {
    switch self {
    case .campaigns, .campaign,
      .campaignFailed, .campaignPending,
      .campaignTelling, .campaignQuestion,
      .campaignDisputed,
      .campaignUnreadable,
      .campaignSignedOut, .character, .dice:
      true
    default:
      false
    }
  }

  /// How the seeded campaign is set up.
  var seed: SeedData.Kind {
    switch self {
    case .campaignPending:
      .pending
    case .campaignTelling:
      .telling
    case .campaignQuestion:
      .question
    case .campaignDisputed:
      .drafted
    case .campaignUnreadable:
      .damaged
    default:
      .played
    }
  }

  /// Whether the campaign screen shows a
  /// turn being played.
  var isPlaying: Bool {
    self == .campaignTelling
  }

  /// The problem the campaign screen shows.
  var problem: TurnProblem? {
    switch self {
    case .campaignFailed:
      .failed
    case .campaignDisputed:
      .disputed
    default:
      nil
    }
  }

  /// Sets `defaults` up for this screen: the
  /// reminder on for `settingsOn`, off
  /// otherwise; and turns played by the
  /// scripted sample, except on
  /// `campaignSignedOut`, which asks to
  /// sign in.
  func prepare(_ defaults: UserDefaults) {
    let isOn = self == .settingsOn
    defaults.set(
      isOn, forKey: Reminder.onKey
    )
    defaults.set(
      self != .campaignSignedOut,
      forKey: Narrators.sampleKey
    )
  }

  /// Whether ChatGPT is signed in.
  var isSignedIn: Bool {
    self == .settingsSignedIn
  }

  /// What the sign-in shows first.
  var signInProblem: SignInProblem? {
    self == .settingsSignInFailed
      ? .failed : nil
  }

  /// The models Settings offers when
  /// signed in.
  var models: [ListedModel] {
    guard isSignedIn else {
      return []
    }
    return [
      ListedModel(
        slug: "sample",
        displayName: "Sample Model",
        visibility: "list"
      ),
      ListedModel(
        slug: "sample-mini",
        displayName: "Sample Mini",
        visibility: "list"
      ),
    ]
  }

  /// The screen's ChatGPT account, kept in
  /// memory and offline: signed in as a
  /// sample player for `settingsSignedIn`.
  func account() -> ChatGPTAccount {
    let session = Session(
      client: "oaiapp_test",
      access: "access",
      refresh: "refresh",
      expiry: .distantFuture,
      email: "player@example.com"
    )
    let kept = Credentials(
      host: "host",
      client: session.client,
      session: isSignedIn ? session : nil
    )
    return ChatGPTAccount(
      vault: MemoryVault(kept),
      transport: Offline(),
      now: Date.init
    )
  }
}

/// No network, so UI and snapshot tests
/// never reach ChatGPT.
struct Offline: Transport {
  func send(
    _: URLRequest,
    line _: (Int, String) throws -> Void
  ) throws -> Int {
    throw URLError(.notConnectedToInternet)
  }
}
