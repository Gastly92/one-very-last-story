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
    case .campaignUnreadable:
      .damaged
    default:
      .played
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
