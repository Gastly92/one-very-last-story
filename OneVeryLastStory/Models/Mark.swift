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

    /// Whether the narrator's word stood
    /// for want of a usable answer.
    var isBlind: Bool {
      [.fallback, .unread, .lapsed]
        .contains(self)
    }
  }

  /// Someone besides the reviewer whose
  /// answer couldn't be used.
  enum Lapse: String, Codable, Sendable {
    /// The Guardian: nothing hurt the
    /// character.
    case guardian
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
  /// What the narrator's correction
  /// changed, if it was used and changed
  /// the turn (since 0.7.5).
  var revised: Revision?
  /// Who else couldn't be read (since
  /// 0.9.0; `nil`: no one).
  var lapse: Lapse?
  /// The judge's ruling, if the turn left
  /// the character with nothing (since
  /// 0.9.0).
  var fate: Fate?
  /// What the Joker had to do with it (since
  /// 0.15.0; `nil`: nothing).
  var joker: Hand?
}

/// A reading of the clock waits are timed
/// by.
typealias Moment = ContinuousClock.Instant

/// Seconds a turn kept the player
/// waiting: for the narrator's steps, and
/// for its review (the reviewer's
/// reading, the narrator's correction and
/// the judge's rulings). The Guardian's
/// share, asked beside the reviewer, and
/// the judge's are kept apart too, so a
/// slow one shows (since 0.9.0; `nil`: not
/// asked). A step that
/// stopped before it was saved isn't
/// counted.
struct Wait: Codable, Equatable, Sendable {
  var telling = 0.0
  var reviewing = 0.0
  var guarding: Double?
  var judging: Double?
  /// For the Joker, before a ruling (since
  /// 0.15.0).
  var joking: Double?

  var total: Double { telling + reviewing }

  /// Adds a wait for the judge.
  mutating func judge(_ time: Double) {
    reviewing += time
    judging = (judging ?? 0) + time
  }

  /// Adds a wait for the Joker.
  mutating func joke(_ time: Double) {
    reviewing += time
    joking = (joking ?? 0) + time
  }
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
      notes: refused.isEmpty ? nil : refused,
      revised: revised,
      lapse: guarded?.dropped == true
        ? .guardian : nil,
      fate: toll?.fate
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

private extension Mark {
  /// The Turns screen's line for harm that
  /// was dropped.
  var shelter: String? {
    lapse == .guardian
      ? String(localized: """
        Guardian couldn’t be read; nothing \
        hurt you
        """) : nil
  }
}

private extension Fate {
  /// The Turns screen's line for the
  /// judge's ruling, with its reason, which
  /// isn't translated.
  var title: String {
    guard isDead else {
      return String(localized: """
        Judge spared you: \(reason)
        """)
    }
    guard let way else {
      return String(localized: """
        Judge ruled the death final: \
        \(reason)
        """)
    }
    return way.isDark
      ? String(localized: """
        Judge allowed a dark bargain: \
        \(reason)
        """)
      : String(localized: """
        Judge allowed a way back: \
        \(reason)
        """)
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
    let revised = mark.revised.map(\.note)
    let lines = [
      mark.outcome.title,
      revised,
      mark.shelter,
      mark.joker?.title,
      mark.fate?.title,
      String(
        localized: "Waited \(whole) seconds"
      ),
    ]
    return lines.compactMap(\.self)
      + Self.refusals(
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
}
