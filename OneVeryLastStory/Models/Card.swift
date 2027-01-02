import Foundation

/// A roll, harm or a fall in the story, as
/// it's drawn there (since 0.19.0): what was
/// rolled, for what, and how it came out.
struct Card: Equatable, Sendable {
  enum Tone: Equatable, Sendable {
    case good, bad, plain
  }

  /// The number on the die, if one was
  /// rolled that says it all.
  var die: String?
  /// The picture shown without one.
  var symbol = "burst.fill"
  var title: String
  /// The sums, or what was found.
  var detail: String?
  /// How it came out, in a word.
  var verdict: String?
  var tone = Tone.plain
}

extension Roll {
  var card: Card {
    var drawn = Card(
      die: "\(result)",
      title: title,
      tone: passed ? .good : .bad
    )
    if let game {
      drawn.detail = noted(game)
    } else if passed, let search {
      drawn.detail = noted(search)
      drawn.tone = tone(of: search)
    } else {
      let parts = sum
      drawn.detail = String(localized: """
        Rolled \(parts), needed \(target)
        """)
      drawn.verdict = passed
        ? String(localized: "Success")
        : String(localized: "Failure")
    }
    if let loss {
      drawn.detail = [drawn.detail, loss]
        .compactMap(\.self)
        .joined(separator: "\n")
    }
    return drawn
  }

  /// A search that came off: good if it
  /// found something, bad if it set off a
  /// trap.
  private func tone(
    of search: Sweep
  ) -> Card.Tone {
    guard search.sprung == nil else {
      return .bad
    }
    return worked ? .good : .plain
  }
}

extension Hit {
  /// Harm to the character is bad news;
  /// anyone else's is for the player to
  /// judge.
  var card: Card {
    Card(
      symbol: stopped
        ? "shield.fill" : "burst.fill",
      title: title,
      detail: outcome.capital,
      tone: who == nil
        && (isDeadly || harm > 0)
        ? .bad : .plain
    )
  }
}

extension Downed {
  var card: Card {
    Card(
      symbol: "person.fill.xmark",
      title: who,
      verdict: verdict
    )
  }
}

private extension String {
  /// With a capital.
  var capital: String {
    prefix(1).uppercased() + dropFirst()
  }
}
