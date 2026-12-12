extension Sample {
  /// The sample's reading of a turn: the
  /// changes of the outcome whose text the
  /// draft opens with, or none (a nudge, or
  /// a turn the character couldn't afford).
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
      found?.effects ?? [],
      evidence: first
    )
  }
}
