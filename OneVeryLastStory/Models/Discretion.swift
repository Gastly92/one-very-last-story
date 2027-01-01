/// Keeping the Keeper's check from giving
/// away what someone hides: what it says is
/// read by the narrator, and its questions
/// by the player.
extension ReviewRequest {
  /// What the narrator is told instead of
  /// evidence that names a hidden thing.
  static let discreet = """
    Nothing is found on anyone, or in the \
    place, but what the sheets list or a \
    `search` found.
    """

  /// Everyone's sheet but the character's,
  /// and those of the place's spots.
  var sheets: [Companion] {
    party + others + spots
  }

  /// What people and places hide that isn't
  /// known from anywhere else, by name.
  private var hushed: [String] {
    let all = sheets
    let seen = items + all.flatMap(\.items)
    let names = seen.map(\.item.folded)
    return all.flatMap(\.secrets)
      .map(\.stack.item)
      .filter {
        !names.contains($0.folded)
      }
  }

  /// Whether `words` name any of it.
  private func leaks(
    _ words: String
  ) -> Bool {
    hushed.contains(where: words.names)
  }

  /// Whether `effect` is of a hidden thing
  /// the turn itself doesn't name.
  private func leaks(
    _ effect: Effect
  ) -> Bool {
    let told = ([message] + text + answers)
      .joined(separator: "\n")
    let hidden = hushed.filter {
      !told.names($0)
    }
    let words = effect.receipt
    return hidden.contains(
      where: words.names
    )
  }

  /// Whether `way` names any of it.
  private func leaks(_ way: Way?) -> Bool {
    guard let way else {
      return false
    }
    let things = way.things.map(\.item)
    return leaks(
      ([way.how, way.mark] + things)
        .joined(separator: "\n")
    )
  }

  /// Whether `review` would tell more than
  /// it may, other than in its evidence.
  func tells(_ review: Review) -> Bool {
    switch review {
    case .unclear(let question):
      leaks(question)
    case let .changes(effects, _, _, asides):
      leaks(asides.way)
        || leaks(asides.place ?? "")
        || effects.contains(where: leaks)
    }
  }

  /// `review` with whatever names a hidden
  /// thing left out; `nil` if it's a
  /// question.
  func discreet(
    _ review: Review
  ) -> Review? {
    switch review {
    case .unclear(let question):
      return leaks(question) ? nil : review
    case let .changes(
      effects, evidence, minutes, asides
    ):
      var kept = asides
      if leaks(kept.way) {
        kept.way = nil
      }
      if leaks(kept.place ?? "") {
        kept.place = nil
      }
      return .changes(
        effects.filter { !leaks($0) },
        evidence: leaks(evidence)
          ? Self.discreet : evidence,
        minutes: minutes,
        asides: kept
      )
    }
  }
}

extension String {
  /// Whether `name` is in it, in any case.
  /// The end of a longer word isn't ("ring"
  /// in "during"), in scripts with capital
  /// letters: others don't space words.
  func names(_ name: String) -> Bool {
    let words = lowercased()
    let sought = name.folded
    var rest = words[...]
    while !sought.isEmpty,
      let hit = rest.range(of: sought) {
      let before = words[..<hit.lowerBound]
        .last
      if before?.isCased != true {
        return true
      }
      rest = rest[hit.upperBound...]
    }
    return false
  }
}
