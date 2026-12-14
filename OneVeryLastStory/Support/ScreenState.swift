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
      .campaignUnreadable, .character, .dice:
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
  /// otherwise.
  func prepare(_ defaults: UserDefaults) {
    let isOn = self == .settingsOn
    defaults.set(
      isOn, forKey: Reminder.onKey
    )
  }
}
