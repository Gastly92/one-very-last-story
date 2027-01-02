import Foundation
import ScreenJumps

/// What each screen state needs before it's
/// shown, for UI and snapshot tests.
extension ScreenID {
  /// Screens shown with the seeded
  /// campaign; the rest show an empty app.
  var isSeeded: Bool {
    switch self {
    case .campaigns, .campaignsWriting,
      .campaign,
      .campaignFailed, .campaignPending,
      .campaignTelling, .campaignQuestion,
      .campaignUnreadable, .campaignEnded,
      .campaignLong, .campaignFallen,
      .campaignSignedOut,
      .campaignSignedOutPending,
      .campaignPlanNotice, .character,
      .characterSeeking,
      .skills, .journal, .journalWriting,
      .style, .turns:
      true
    default:
      false
    }
  }

  /// How the seeded campaign is set up.
  var seed: SeedData.Kind {
    switch self {
    case .campaignPending,
      .campaignSignedOutPending:
      .pending
    case .campaignTelling,
      .campaignsWriting, .journalWriting:
      .telling
    case .campaignQuestion:
      .question
    case .campaignUnreadable:
      .damaged
    case .campaignEnded:
      .ended
    case .campaignLong:
      .long
    case .campaignFallen:
      .fallen
    case .characterSeeking:
      .seeking
    default:
      .played
    }
  }

  /// Whether the screen shows a turn being
  /// played.
  var isPlaying: Bool {
    seed == .telling
  }

  /// The problem the campaign screen shows.
  var problem: TurnProblem? {
    switch self {
    case .campaignFailed:
      TurnProblem(TurnError.stale)
    default:
      nil
    }
  }

  /// The idea kept as typed: shown by the
  /// new-adventure screens that have one,
  /// and waiting behind + in `campaigns`
  /// (a UI test closes and reopens the
  /// sheet with it).
  var idea: String {
    switch self {
    case .pitchIdea, .pitchWriting,
      .pitchFailed, .campaigns:
      SeedData.idea
    default:
      ""
    }
  }

  /// The problem the new-adventure screen
  /// shows.
  var pitchProblem: PitchProblem? {
    self == .pitchFailed
      ? PitchProblem(ChatGPTError.cutOff)
      : nil
  }

  /// Sets `defaults` up for this screen:
  /// the idea kept as typed;
  /// and turns played by the scripted
  /// sample, except on the screens that
  /// show ChatGPT's own notices.
  func prepare(_ defaults: UserDefaults) {
    defaults.set(
      idea, forKey: Opening.draftKey
    )
    defaults.set(
      !showsChatGPT,
      forKey: Narrators.sampleKey
    )
  }

  /// Screens that ask to sign in, or show
  /// the plan notice, instead of playing
  /// the sample.
  private var showsChatGPT: Bool {
    switch self {
    case .campaignSignedOut,
      .campaignSignedOutPending,
      .campaignPlanNotice, .pitchSignedOut,
      .pitchPlanNotice:
      true
    default:
      false
    }
  }

  /// Whether ChatGPT is signed in: in
  /// Settings, and for the plan notices
  /// (an upgrade from 0.5.2 with its
  /// switch off).
  var isSignedIn: Bool {
    switch self {
    case .settingsSignedIn,
      .campaignPlanNotice, .pitchPlanNotice:
      true
    default:
      false
    }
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
    let names = [
      "Sample Model", "Sample Mini",
    ]
    let slugs = ["sample", "sample-mini"]
    return zip(slugs, names).map {
      ListedModel(
        slug: $0,
        displayName: $1,
        visibility: "list"
      )
    }
  }

  /// The screen's ChatGPT account, kept in
  /// memory and offline: signed in as a
  /// sample player when `isSignedIn`.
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

/// UI tests jump between the screens
/// within one launch (`ScreenHost`'s
/// `screenJumps`).
extension ScreenID: Jumpable {}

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
