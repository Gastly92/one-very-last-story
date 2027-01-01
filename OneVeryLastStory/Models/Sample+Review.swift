extension Sample {
  /// The sample's reading of a turn: the
  /// changes of the outcome whose text the
  /// draft opens with, or none (a nudge, or
  /// a turn the character couldn't afford).
  /// Anyone it hurts meets it plainly.
  static func review(
    _ request: ReviewRequest
  ) -> Review {
    let first = request.text.first ?? ""
    let outcomes = beats
      .flatMap(\.options)
      .flatMap { option in
        [option.pass, option.check?.fail]
          .compactMap(\.self)
      }
    let found = outcomes.first {
      $0.text == first
    }
    return .changes(
      (found?.effects ?? [])
        + request.rolls.flatMap {
          $0.game?.effects(won: $0.passed)
            ?? []
        },
      evidence: first,
      asides: Asides(
        wards: request.foes.map(\.plain)
      )
    )
  }

  /// Plain sheets, but the stranger has
  /// something up a sleeve.
  static func sheets(
    _ casting: Casting
  ) -> [Companion] {
    let who = String(
      localized: "The stranger"
    )
    return casting.plain.map {
      var made = $0
      made.secrets = made.name == who
        ? [button] : []
      made.items += made.name == who
        ? [Stack(.gold, count: 1)] : []
      return made
    }
  }
}

/// The scripted sample's reviewer: it finds
/// the outcome whose text the draft opens
/// with and reports that outcome's changes.
struct SampleReviewer: Reviewer {
  func review(
    _ request: ReviewRequest
  ) -> Review {
    Sample.review(request)
  }
}
