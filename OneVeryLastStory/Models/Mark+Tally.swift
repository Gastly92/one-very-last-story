extension Save {
  /// How the marked turns' reviews came
  /// out (each disputed turn under one
  /// of the four ways it ended), what
  /// they asked and refused,
  /// the turns flagged as wrong, and the
  /// typical wait.
  var tally: [Fact] {
    let marks = log.compactMap(\.mark)
    let all = marks.count
    let outcomes = marks.map(\.outcome)
    func count(
      _ wanted: Mark.Outcome...
    ) -> Int {
      outcomes.filter {
        wanted.contains($0)
      }.count
    }
    // A turn no review read is neither
    // agreed nor disputed.
    let read = all - count(.unread)
    let disputed = read - count(.agreed)
    let asked = marks.map(\.questions)
      .reduce(0, +)
    let refused = marks.map(\.refused)
      .reduce(0, +)
    let wrong = log.filter {
      flagged.contains($0.id)
    }.count
    return [
      Fact(
        String(
          localized: "Keeper disagreed"
        ),
        String(
          localized: "\(disputed) of \(read)"
        )
      ),
      Fact(
        String(localized: """
          Narrator revised; Keeper agreed
          """),
        count(.corrected).formatted()
      ),
      Fact(
        String(
          localized: "Settled by the judge"
        ),
        count(.narrator, .review).formatted()
      ),
      Fact(
        String(
          localized: "Judge couldn’t rule"
        ),
        count(.fallback).formatted()
      ),
      Fact(
        String(localized: """
          Agreed on a second look
          """),
        count(.reread).formatted()
      ),
      Fact(
        String(localized: """
          Keeper couldn’t be read
          """),
        count(.unread, .lapsed).formatted()
      ),
      Fact(
        String(localized: """
          Guardian couldn’t be read
          """),
        marks.filter { $0.lapse != nil }
          .count.formatted()
      ),
      Fact(
        String(localized: "Questions asked"),
        asked.formatted()
      ),
      Fact(
        String(localized: "Steps refused"),
        refused.formatted()
      ),
      Fact(
        String(
          localized: "Flagged as wrong"
        ),
        wrong.formatted()
      ),
      Fact(
        String(
          localized: "Tries that stopped"
        ),
        stops.formatted()
      ),
      Fact(
        String(localized: "Typical wait"),
        Wait.typical(
          marks.map(\.waited.total)
        )
      ),
      Fact(
        String(localized: "Typical check"),
        Wait.typical(
          marks.map(\.waited.reviewing)
        )
      ),
    ] + asides(marks.map(\.waited))
  }

  /// The typical wait for the Guardian, the
  /// judge and the Joker, once asked.
  private func asides(
    _ waits: [Wait]
  ) -> [Fact] {
    let guarding = waits.compactMap(
      \.guarding
    )
    let judging = waits.compactMap(\.judging)
    let facts = [
      (
        String(localized: """
          Typical wait for the Guardian
          """),
        guarding
      ),
      (
        String(localized: """
          Typical wait for the judge
          """),
        judging
      ),
      (
        String(localized: """
          Typical wait for the Joker
          """),
        waits.compactMap(\.joking)
      ),
    ]
    return facts.compactMap { label, waits in
      waits.isEmpty ? nil
        : Fact(label, Wait.typical(waits))
    }
  }
}
