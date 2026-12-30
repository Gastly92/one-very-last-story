import Foundation

/// The harm a turn ends on (since 0.9.0),
/// as the narrator gives it with `finish`:
/// what's coming, in a few words, and the
/// size of its damage die. The app rolls
/// it against the Guardian's defense once
/// the turn is settled (`Pending.weighing`).
struct Blow: Codable, Equatable, Sendable {
  /// The longest words kept, in
  /// characters.
  static let length = 80

  /// E.g. "an arrow from the dark".
  let what: String
  /// The die's sides; `nil`: something no
  /// die fits, that nobody survives by
  /// luck (a fall of 20 stories).
  let die: Int?
  /// The narrator's view of the play
  /// (`Roll.plays`), added to the
  /// character's defense.
  var play = 0
}

extension Dice {
  /// The dice harm and defense roll.
  static let sizes = [4, 6, 8, 10, 12, 20]

  /// The real die nearest to one of
  /// `sides` a model asked for; `nil` for
  /// none (0, which it fills in).
  static func size(
    _ sides: Int?
  ) -> Int? {
    guard let sides, sides > 0 else {
      return nil
    }
    return sizes.last { $0 <= sides }
      ?? sizes[0]
  }

  /// A die of `sides`.
  static func cast(_ sides: Int) -> Int {
    Int.random(in: 1...sides)
  }
}

/// A blow, or a condition's harm, once
/// it's rolled: the damage dice, what met
/// them, and what was left.
struct Hit: Codable, Equatable, Sendable {
  let what: String
  /// The damage rolled; none for a blow no
  /// die fits, or one that was stopped.
  var dice: [Int] = []
  /// The layer that met it, if one did,
  /// and its defense die's roll.
  var layer: String?
  var defense: Int?
  /// Whether that layer is immune to it.
  var stopped = false
  /// The narrator's view of the play, if
  /// it added anything.
  var play: Int?
  /// How many of the turn's paragraphs
  /// were told before it.
  var after = 0

  /// Whether no die fit it, and nothing
  /// stopped it.
  var isDeadly: Bool {
    dice.isEmpty && !stopped
  }

  /// The harm that got through: never
  /// below none.
  var harm: Int {
    max(0, total)
  }

  /// What it was, as a line starts.
  private var title: String {
    what.prefix(1).uppercased()
      + what.dropFirst()
  }

  private var total: Int {
    dice.reduce(0, +) - (defense ?? 0)
      - (play ?? 0)
  }

  /// The dice and what met them, e.g.
  /// "6 − 3 (Mail)".
  private var sum: String {
    let rolled = dice.map { "\($0)" }
      .joined(separator: " + ")
    var parts = rolled
    if let layer, let defense {
      parts = Roll.adding(
        -defense, layer, to: parts
      )
    }
    if let play {
      parts = Roll.adding(
        -play,
        String(localized: "your play"),
        to: parts
      )
    }
    return parts
  }

  /// The story's line for it, e.g. "An
  /// arrow from the dark: harm 6 − 3
  /// (Mail) = 3".
  var summary: String {
    if stopped {
      let name = layer ?? ""
      return String(localized: """
        \(title): \(name) stops it
        """)
    }
    guard !dice.isEmpty else {
      return String(
        localized: "\(title): deadly"
      )
    }
    let parts = sum
    guard total > 0 else {
      return String(localized: """
        \(title): harm \(parts), so none
        """)
    }
    return parts == "\(total)"
      ? String(localized: """
        \(title): harm \(parts)
        """)
      : String(localized: """
        \(title): harm \(parts) = \(total)
        """)
  }
}
