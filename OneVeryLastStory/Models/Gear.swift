import Foundation

/// Things the sample's character can carry.
enum Gear: String, Codable, CaseIterable {
  case gold, lantern, lockpicks, dagger
  case rope, charm

  var name: String {
    switch self {
    case .gold:
      String(localized: "Gold")
    case .lantern:
      String(localized: "Lantern")
    case .lockpicks:
      String(localized: "Lockpicks")
    case .dagger:
      String(localized: "Dagger")
    case .rope:
      String(localized: "Rope")
    case .charm:
      String(localized: "Lucky charm")
    }
  }
}

/// A turn as 0.2.0 saved it: a sample
/// choice and its roll.
struct Turn: Codable, Equatable, Sendable {
  let scene: Int
  let choice: Int
  let roll: Int?
}

/// The dice.
enum Dice {
  /// A twenty-sided die.
  static func d20() -> Int {
    Int.random(in: 1...20)
  }
}
