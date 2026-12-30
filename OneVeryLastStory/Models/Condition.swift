import Foundation

/// Harm that lasts (since 0.9.0): freezing,
/// a poison, a fever, in the story's
/// words. The app rolls its die by the
/// clock, as the Keeper says how much time
/// each turn took, and it wears at the
/// innermost layers, past what's worn over
/// them, until the story ends it.
struct Condition: Codable, Equatable,
  Identifiable, Sendable {
  /// The most at once, and the longest
  /// name and end kept, in characters.
  static let most = 6
  static let nameLength = 40
  static let endsLength = 200
  /// The shortest and longest time between
  /// rolls, in minutes: a minute to a
  /// year.
  static let spans = 1...525_600
  /// The most often one the judge leaves
  /// rolls: time to find help.
  static let slow = 60
  /// The most rolls in one turn: however
  /// much time passes, nobody wastes away
  /// unseen.
  static let rolls = 3

  let name: String
  /// Its damage die's sides.
  let die: Int
  /// How often it's rolled, in minutes.
  let every: Int
  /// What would end it, as the character
  /// knows it.
  let ends: String
  /// The minutes since it was last rolled.
  var worn = 0

  var id: String { name }

  /// The entry as kept: trimmed, cut and
  /// held to the bounds above, with a real
  /// die. `nil` without a name or a die.
  var kept: Self? {
    let short = name.cut(to: Self.nameLength)
    guard !short.isEmpty,
      let size = Dice.size(die)
    else { return nil }
    return Self(
      name: short,
      die: size,
      every: every.held(to: Self.spans),
      ends: ends.cut(to: Self.endsLength),
      worn: worn
    )
  }

  /// How often it's rolled once `minutes`
  /// more have passed, and the minutes
  /// left over. Time past the most rolls
  /// is let go.
  func due(
    after minutes: Int
  ) -> (rolls: Int, worn: Int) {
    let time = worn + minutes.held(
      to: 0...Self.spans.upperBound
    )
    return (
      rolls: min(time / every, Self.rolls),
      worn: time % every
    )
  }

  /// This one, rolled no more often than
  /// `slow`.
  var slowed: Self {
    Self(
      name: name,
      die: die,
      every: max(every, Self.slow),
      ends: ends
    )
  }
}

extension [Condition] {
  /// Where the one named `name` is, in any
  /// case.
  func slot(of name: String) -> Int? {
    let key = name
      .cut(to: Condition.nameLength)
      .lowercased()
    return firstIndex {
      $0.name.lowercased() == key
    }
  }
}

extension Save {
  /// Starts `condition`, or changes the
  /// one of its name, whose clock runs on.
  mutating func afflict(
    _ condition: Condition
  ) throws {
    guard var entry = condition.kept else {
      throw LedgerError.missing(
        condition.name
      )
    }
    if let slot = conditions.slot(
      of: entry.name
    ) {
      entry.worn = conditions[slot].worn
      conditions[slot] = entry
      return
    }
    guard conditions.count < Condition.most
    else {
      throw LedgerError.tooMany(entry.name)
    }
    conditions.append(entry)
  }

  /// Sets how long ago each condition, and
  /// each critical need, was last rolled,
  /// by its name.
  mutating func wind(_ worn: [String: Int]) {
    for slot in conditions.indices {
      let name = conditions[slot].name
      conditions[slot].worn = worn[name]
        ?? conditions[slot].worn
    }
    for slot in needs.indices {
      let need = needs[slot]
      upkeep.needs[slot].worn
        = worn[need.name] ?? need.worn
    }
  }

  /// Ends the condition named `name`.
  mutating func relieve(
    _ name: String
  ) throws {
    guard let slot = conditions.slot(
      of: name
    ) else {
      throw LedgerError.missing(name)
    }
    conditions.remove(at: slot)
  }
}
