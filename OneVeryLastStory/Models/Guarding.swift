/// What the Guardian sees of a turn that
/// hurts the character, or while something
/// that lasts does (since 0.9.0): what's
/// coming, never the size of its die, and
/// what the character has against it.
struct Peril: Equatable, Sendable {
  /// What an answer rests on: it holds only
  /// while the character has the same.
  struct Sight: Codable, Equatable,
    Sendable {
    let layers: [Layer]
    let items: [Stack]
    let conditions: [Condition]
    var others: [Target]?

    /// Whether the character of `peril`
    /// has the same.
    func fits(_ peril: Peril) -> Bool {
      layers == peril.layers
        && items == peril.items
        && conditions == peril.conditions
        && others ?? [] == peril.others
    }
  }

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
  /// Those with the character whom it ends
  /// on a blow for (since 0.11.0).
  var others: [Target] = []

  var sight: Sight {
    Sight(
      layers: layers,
      items: items,
      conditions: conditions,
      others: others
    )
  }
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
  /// The same for those with the character
  /// (since 0.11.0).
  var others: [Ward]?
  var stops: [Stop] = []
  /// Why the character should live, in case
  /// this kills them: for the judge.
  var plea = ""
  /// Whether no answer could be used, even
  /// asked again: then nothing hurts the
  /// character, or those with them, this
  /// turn.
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
      $0.name
        .cut(to: Condition.nameLength)
        .lowercased() == key
    }?.layer
  }
}

extension Peril {
  /// Whether `guarding` answers it: with a
  /// defense if there's a blow, and only
  /// lasting harm there is kept off, each
  /// by a layer that can (`flaw`), and with
  /// one for each of the others hurt.
  /// Otherwise why not, for the note.
  func problem(
    with guarding: Guarding
  ) -> String? {
    if let stray = guarding.stops.first(
      where: {
        conditions.slot(of: $0.name) == nil
      }
    ) {
      return """
        there's no lasting harm \(stray.name)
        """
    }
    var meeting = guarding.stops.map(\.layer)
    if blow != nil {
      guard let defense = guarding.defense
      else {
        return "it names no defense"
      }
      meeting.append(defense.layer)
    }
    return meeting.lazy
      .compactMap(layers.flaw).first
      ?? others.problem(
        with: guarding.others ?? []
      )
  }

  /// A blow met plainly, by the outermost
  /// layer still holding, with the smallest
  /// die: the scripted sample's.
  var plain: Guarding {
    Guarding(
      defense: blow.map { _ in
        layers.plain
      },
      others: others.map(\.plain)
    )
  }
}
