/// What the Guardian sees of a turn that
/// hurts the character, or while something
/// that lasts does (since 0.9.0): what's
/// coming, never the size of its die, and
/// what the character has against it.
struct Peril: Equatable, Sendable {
  let message: String
  let text: [String]
  let layers: [Layer]
  let items: [Stack]
  /// The blow's words, if the turn ends
  /// on one.
  let blow: String?
  /// The lasting harm the character has,
  /// or that starts with this turn.
  let conditions: [Condition]
}

/// How a layer meets a blow.
struct Defense: Codable, Equatable,
  Sendable {
  enum Answer: Codable, Equatable,
    Sendable {
    /// It takes some off: a die of so many
    /// sides.
    case die(Int)
    /// It doesn't slow it: the blow goes
    /// on to the next layer in.
    case through
    /// It can't be hurt by it.
    case immune
  }

  let layer: String
  let answer: Answer
}

/// The Guardian's answer.
struct Guarding: Codable, Equatable,
  Sendable {
  /// A lasting harm that a layer keeps
  /// off.
  struct Stop: Codable, Equatable,
    Sendable {
    let name: String
    let layer: String
  }

  /// How the blow is met; `nil` with no
  /// blow.
  var defense: Defense?
  var stops: [Stop] = []
  /// Why the character should live, in case
  /// this kills them: for the judge.
  var plea = ""
  /// Whether no answer could be used, even
  /// asked again: then nothing hurts the
  /// character this turn.
  var dropped = false

  /// No usable answer.
  static let unread = Self(dropped: true)

  /// The layer that keeps off the harm
  /// named `name`, if one does.
  func stop(of name: String) -> String? {
    let key = name
      .cut(to: Condition.nameLength)
      .lowercased()
    return stops.first {
      $0.name.lowercased() == key
    }?.layer
  }
}

extension Peril {
  /// Whether `guarding` answers it: with a
  /// defense if there's a blow, by a layer
  /// the character has, which isn't broken
  /// while another still holds. Otherwise
  /// why not, for the note.
  func problem(
    with guarding: Guarding
  ) -> String? {
    guard blow != nil, !layers.isEmpty
    else {
      return nil
    }
    guard let defense = guarding.defense
    else {
      return "it names no defense"
    }
    guard let slot = layers.slot(
      of: defense.layer
    ) else {
      return """
        there's no layer \(defense.layer)
        """
    }
    let broken = layers[slot].now == 0
      && layers.contains { $0.now > 0 }
    return broken
      ? "\(defense.layer) is broken" : nil
  }

  /// A blow met plainly, by the outermost
  /// layer still holding, with the smallest
  /// die: the scripted sample's.
  var plain: Guarding {
    let layer = layers.first { $0.now > 0 }
    return Guarding(
      defense: blow.map { _ in
        Defense(
          layer: layer?.name ?? "",
          answer: .die(Dice.sizes[0])
        )
      }
    )
  }
}
