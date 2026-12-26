import Foundation

/// The steps of writing a new adventure,
/// in order, shown as each is reached so
/// the wait never looks like a hang.
enum WritingStep: Int, CaseIterable,
  Identifiable, Sendable {
  /// Signing in and picking the model.
  case asking
  /// The opening and the character.
  case writing
  /// The check that the kit is complete.
  case checking

  var id: Int { rawValue }

  var title: String {
    switch self {
    case .asking:
      String(localized: "Reaching ChatGPT")
    case .writing:
      String(localized: """
        Writing the opening and your \
        character
        """)
    case .checking:
      String(localized: """
        Checking your character has \
        everything they need
        """)
    }
  }

  /// Whether it's the step being done
  /// when `current` is.
  func isCurrent(_ current: Self) -> Bool {
    self == current
  }

  /// Its symbol when `current` is being
  /// done: done, doing or still to do.
  func symbol(at current: Self) -> String {
    if rawValue < current.rawValue {
      return "checkmark.circle.fill"
    }
    return isCurrent(current)
      ? "pencil.circle" : "circle"
  }
}

/// Told each step as a writer reaches it.
typealias Progress =
  @MainActor @Sendable (WritingStep) -> Void

/// The ideas the new-adventure box shows
/// before the player types, one each time.
enum Ideas {
  static let all = [
    String(localized: """
      A lighthouse keeper who hears the \
      sea talk
      """),
    String(localized: """
      A courier with a letter nobody \
      should read
      """),
    String(localized: """
      The last baker in a city under \
      siege
      """),
    String(localized: """
      A retired thief asked for one more \
      favour
      """),
    String(localized: """
      A botanist on a station where \
      something else is growing
      """),
    String(localized: """
      A ghost who doesn’t know who \
      killed them
      """),
  ]

  /// The idea at `index` (wrapping round),
  /// or any of them.
  static func pick(_ index: Int?) -> String {
    let count = all.count
    let slot = index
      ?? Int.random(in: 0..<count)
    return all[slot % count]
  }
}
