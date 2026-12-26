import Foundation

/// How a finished turn went (since
/// 0.7.0): how its review came out, what
/// was asked and refused on the way, and
/// how long the player waited. Kept with
/// the turn (`Entry.mark`), so play
/// itself shows how often the review
/// disagrees and what it costs.
struct Mark: Codable, Equatable, Sendable {
  /// How the review came out.
  enum Outcome: String, Codable, Sendable {
    /// It read the narrator's changes.
    case agreed
    /// It read others, and the narrator's
    /// correction settled it.
    case corrected
    /// It read others, the narrator's
    /// correction changed nothing or
    /// wasn't used, and read again it
    /// agreed.
    case reread
    /// The judge ruled for the narrator's
    /// changes.
    case narrator
    /// The judge ruled, and the review's
    /// changes replaced the narrator's.
    case review
    /// The judge's answer couldn't be
    /// used, or it ruled for a reading
    /// that couldn't be staged: the
    /// narrator's changes stood.
    case fallback
    /// The review's answer couldn't be
    /// used, twice: the narrator's
    /// changes stood, unreviewed.
    case unread
    /// It read others and the narrator
    /// corrected the turn, but its
    /// second look couldn't be used: the
    /// corrected turn stood.
    case lapsed

    /// The Turns screen's line for it.
    var title: String {
      switch self {
      case .agreed:
        String(localized: "Review agreed")
      case .corrected:
        String(
          localized: "Narrator corrected it"
        )
      case .reread:
        String(localized: """
          Review agreed on a second look
          """)
      case .narrator:
        String(localized: """
          Judge kept the narrator’s changes
          """)
      case .fallback:
        String(localized: """
          Judge couldn’t rule; narrator’s \
          changes kept
          """)
      case .review:
        String(localized: """
          Judge took the review’s changes
          """)
      case .unread:
        String(localized: """
          Review couldn’t be read; \
          narrator’s changes kept
          """)
      case .lapsed:
        String(localized: """
          Review disagreed; its second \
          look couldn’t be read
          """)
      }
    }
  }

  var outcome: Outcome
  /// How many questions the review asked
  /// the player.
  var questions: Int
  /// How many of the narrator's steps the
  /// app refused.
  var refused: Int
  var waited: Wait
  /// Why each was refused, with what the
  /// narrator sent (`Refused`), for the
  /// Turns screen (since 0.7.1; `nil`
  /// with none).
  var notes: [String]?
}

/// A reading of the clock waits are timed
/// by.
typealias Moment = ContinuousClock.Instant

/// Seconds a turn kept the player
/// waiting: for the narrator's steps, and
/// for its review (the reviewer's
/// reading, the narrator's correction and
/// the judge's ruling). A step that
/// stopped before it was saved isn't
/// counted.
struct Wait: Codable, Equatable, Sendable {
  var telling = 0.0
  var reviewing = 0.0

  var total: Double { telling + reviewing }
}

extension Pending {
  /// How the review came out, now that it
  /// reads the turn's changes: at once,
  /// after the narrator's correction, or
  /// on a second look at a turn no
  /// correction changed.
  var agreement: Mark.Outcome {
    guard corrected else {
      return .agreed
    }
    return fixed ? .corrected : .reread
  }

  /// How it came out when the review's
  /// answer couldn't be used: with no
  /// review at all, or after one that
  /// disagreed.
  var unreadable: Mark.Outcome {
    corrected ? .lapsed : .unread
  }

  /// The turn's mark, once its review
  /// came out as `outcome`.
  func mark(
    _ outcome: Mark.Outcome
  ) -> Mark {
    Mark(
      outcome: outcome,
      questions: answers.count,
      refused: refused.count,
      waited: waited,
      notes: refused.isEmpty ? nil : refused
    )
  }
}

/// A count on the Turns screen.
struct Fact: Identifiable, Equatable {
  let label: String
  let value: String

  var id: String { label }

  init(_ label: String, _ value: String) {
    self.label = label
    self.value = value
  }
}

/// A finished turn on the Turns screen.
struct TurnRow: Identifiable, Equatable {
  let id: String
  /// E.g. "Turn 1: Pick the lock".
  let title: String
  /// How its review came out, the wait,
  /// and each step the app refused.
  let notes: [String]
  /// Whether the player flagged it as one
  /// the story got wrong.
  let wrong: Bool
  /// Not while a turn is being played.
  let canFlag: Bool

  var flagTitle: String {
    wrong
      ? String(localized: "Remove flag")
      : String(localized: "Flag as wrong")
  }

  var flagSymbol: String {
    wrong ? "flag.fill" : "flag"
  }
}

extension Entry {
  /// The Turns screen's lines for the
  /// turn.
  var notes: [String] {
    guard let mark else {
      return [
        String(localized: """
          Played before turns were marked
          """),
      ]
    }
    let whole = Int(
      mark.waited.total.rounded()
    )
    let lines = [
      mark.outcome.title,
      String(
        localized: "Waited \(whole) seconds"
      ),
    ]
    return lines + Self.refusals(
      mark.notes ?? []
    )
  }

  /// The Turns screen's lines for the
  /// steps the app refused: each note as
  /// the narrator was told it, which
  /// isn't translated.
  static func refusals(
    _ notes: [String]
  ) -> [String] {
    notes.map {
      String(localized: "Refused: \($0)")
    }
  }
}

extension Wait {
  /// E.g. "12 seconds".
  static func seconds(
    _ wait: Double
  ) -> String {
    let whole = Int(wait.rounded())
    return String(
      localized: "\(whole) seconds"
    )
  }

  /// The middle of `waits`, e.g.
  /// "12 seconds"; none count as 0.
  static func typical(
    _ waits: [Double]
  ) -> String {
    let sorted = waits.sorted()
    let middle = sorted.isEmpty
      ? 0 : sorted[sorted.count / 2]
    return seconds(middle)
  }
}

extension Save {
  /// The unfinished turn, with the steps
  /// the app refused so far: why a turn
  /// stopped shows here.
  var unfinished: [TurnRow] {
    guard let pending else {
      return []
    }
    let message = pending.message
    return [
      TurnRow(
        id: pending.id,
        title: String(
          localized: """
            Unfinished turn: \(message)
            """
        ),
        notes: Entry.refusals(
          pending.refused
        ),
        wrong: false,
        canFlag: false
      ),
    ]
  }

  /// The unfinished turn, if there is
  /// one, then every finished turn,
  /// newest first.
  var turnRows: [TurnRow] {
    unfinished + finished
  }

  /// Every finished turn, newest first.
  private var finished: [TurnRow] {
    let turns = log.enumerated().reversed()
    return turns.map { index, entry in
      let number = index + 1
      let message = entry.message
      return TurnRow(
        id: entry.id,
        title: String(
          localized: """
            Turn \(number): \(message)
            """
        ),
        notes: entry.notes,
        wrong: flagged.contains(entry.id),
        canFlag: pending == nil
      )
    }
  }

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
          localized: "Review disagreed"
        ),
        String(
          localized: "\(disputed) of \(read)"
        )
      ),
      Fact(
        String(localized: """
          Corrected by the narrator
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
          Review couldn’t be read
          """),
        count(.unread, .lapsed).formatted()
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
        String(localized: "Typical wait"),
        Wait.typical(
          marks.map(\.waited.total)
        )
      ),
      Fact(
        String(localized: "Typical review"),
        Wait.typical(
          marks.map(\.waited.reviewing)
        )
      ),
    ]
  }
}
