import Foundation

/// What a roll that was a draw for a game
/// came to (since 0.17.0): the roll's own
/// number is the character's, and the
/// highest wins. No two are alike.
struct Draw: Codable, Equatable, Sendable {
  struct Lot: Codable, Equatable, Sendable {
    let who: String
    let number: Int
  }

  /// The numbers on the lots.
  static let numbers = 1...20

  let others: [Lot]
  /// What the character won, or lost.
  var goods: [Stack] = []
  var favors: [String] = []

  /// Who drew highest, if the character drew
  /// `own`.
  func winner(against own: Int) -> Victor {
    let best = others.max {
      $0.number < $1.number
    }
    guard let best, best.number > own else {
      return .hero
    }
    return .other(best.who)
  }

  /// E.g. "gold ×3, a hot meal".
  var things: String {
    (goods.map(\.told) + favors)
      .joined(separator: ", ")
  }

  /// What the character's things changed by,
  /// if it was `won`.
  func effects(won: Bool) -> [Effect] {
    goods.map { stack in
      let item = stack.item
      let count = stack.count
      return won
        ? .add(item: item, count: count)
        : .use(item: item, count: count)
    }
  }
}

extension Stack {
  /// E.g. "coins ×3".
  var told: String {
    count > 1 ? "\(name) ×\(count)" : name
  }
}

extension Roll {
  /// A draw's line in the dice history, e.g.
  /// "You drew 14, Hobb 9: won gold ×3".
  func noted(_ draw: Draw) -> String {
    let things = draw.things
    let others = draw.others
      .map { "\($0.who) \($0.number)" }
      .joined(separator: ", ")
    if passed {
      return things.isEmpty
        ? String(localized: """
          You drew \(result), \(others): \
          you won
          """)
        : String(localized: """
          You drew \(result), \(others): \
          won \(things)
          """)
    }
    return things.isEmpty
      ? String(localized: """
        You drew \(result), \(others): you \
        lost
        """)
      : String(localized: """
        You drew \(result), \(others): lost \
        \(things)
        """)
  }

  /// Its line in the story.
  func told(_ draw: Draw) -> String {
    let line = noted(draw)
    return String(
      localized: "\(title): \(line)"
    )
  }
}
