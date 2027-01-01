/// What the Joker does before the judge
/// rules on a life (since 0.15.0), kept with
/// the turn so it's asked only once.
struct Jest: Codable, Equatable, Sendable {
  /// What the hidden d20 may come to, at
  /// most, for it to be asked.
  static let odds = 10

  /// What happens just then: a gust of wind.
  var gust = ""
  /// The Keeper's way back, darkened: an
  /// offer to sway the judge.
  var way: Way?

  /// Whether it did anything.
  var isPlayed: Bool {
    !gust.isEmpty || way != nil
  }
}

extension Way {
  /// The way as `offer` darkens it: easier
  /// or nearer, at a worse price for good.
  /// It can take less of what the Keeper
  /// asked for, or leave more time, and
  /// stays the same way. `nil` if it isn't a
  /// bargain.
  func darkened(by offer: Self) -> Self? {
    guard let kept = offer.kept,
      kept.mark.folded != mark.folded
    else { return nil }
    guard !kept.things.contains(where: {
      !asks(for: $0)
    }) else { return nil }
    var dark = self
    dark.how = kept.how
    dark.things = things.compactMap { old in
      kept.things.first {
        $0.item.folded == old.item.folded
      }
      .map {
        Stack(
          item: old.item, count: $0.count
        )
      }
    }
    dark.minutes = max(
      minutes, kept.minutes
    )
    dark.mark = kept.mark
    if !kept.weakens.isEmpty {
      dark.weakens = kept.weakens
    }
    dark.isDark = true
    let isEasier = dark.things != things
      || dark.minutes > minutes
      || dark.how != how
    return isEasier ? dark : nil
  }

  /// Whether it takes `thing`, or more.
  private func asks(
    for thing: Stack
  ) -> Bool {
    things.contains {
      $0.item.folded == thing.item.folded
        && $0.count >= thing.count
    }
  }
}

extension Mark {
  /// What the Joker had to do with a turn.
  enum Hand: String, Codable, Sendable {
    /// Something it did behind the turn came
    /// up in it.
    case stir
    /// It stepped in before the judge ruled.
    case gust

    var title: String {
      switch self {
      case .stir:
        String(localized: """
          The Joker had a hand in this
          """)
      case .gust:
        String(localized: """
          The Joker stepped in before the \
          ruling
          """)
      }
    }
  }
}
