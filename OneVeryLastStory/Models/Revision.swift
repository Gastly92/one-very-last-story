import Foundation

/// What the narrator's correction changed
/// in its turn (since 0.7.5), kept with
/// the turn's mark so the Turns screen
/// says what a disagreement led to.
enum Revision: String, Codable, Sendable {
  /// What the turn changes.
  case changes
  /// The story's text.
  case text
  case both
  /// Neither: only its summary, its
  /// journal or where its rolls show.
  case rest

  /// The Turns screen's line for it.
  var note: String {
    switch self {
    case .changes:
      String(localized: """
        Narrator revised the changes
        """)
    case .text:
      String(localized: """
        Narrator revised the story text
        """)
    case .both:
      String(localized: """
        Narrator revised the changes and \
        the story text
        """)
    case .rest:
      String(localized: """
        Narrator revised only the summary, \
        journal or where rolls show
        """)
    }
  }

  init(changes: Bool, text: Bool) {
    switch (changes, text) {
    case (true, true):
      self = .both
    case (true, false):
      self = .changes
    case (false, true):
      self = .text
    case (false, false):
      self = .rest
    }
  }
}

extension Pending {
  /// Notes how the narrator's correction
  /// left the turn: whether it was used
  /// and isn't the turn as it was (`old`,
  /// drafted as `draft`), and what it
  /// changed. Only what the turn says
  /// counts (its changes, its draft and
  /// where its rolls show): the same
  /// changes staged anew aren't a
  /// revision.
  mutating func revise(
    _ old: Pending,
    _ draft: Ending,
    used: Bool
  ) {
    let changes = effects != old.effects
    let rest = self.draft != draft
      || rolls != old.rolls
    fixed = used && (changes || rest)
    guard fixed else {
      return
    }
    revised = Revision(
      changes: changes,
      text: self.draft?.text != draft.text
    )
  }
}

extension Mark.Outcome {
  /// The Turns screen's line for it: who
  /// did what, in order.
  var title: String {
    switch self {
    case .agreed:
      String(localized: "Keeper agreed")
    case .corrected:
      String(localized: """
        Keeper disagreed; narrator revised \
        the turn; Keeper agreed
        """)
    case .reread:
      String(localized: """
        Keeper disagreed; agreed on a \
        second look at the same turn
        """)
    case .narrator:
      String(localized: """
        Keeper disagreed; judge kept the \
        narrator’s changes
        """)
    case .fallback:
      String(localized: """
        Keeper disagreed; judge couldn’t \
        rule; narrator’s changes kept
        """)
    case .review:
      String(localized: """
        Keeper disagreed; judge took the \
        Keeper’s changes
        """)
    case .unread:
      String(localized: """
        Keeper couldn’t be read; \
        narrator’s changes kept unreviewed
        """)
    case .lapsed:
      String(localized: """
        Keeper disagreed; its second look \
        couldn’t be read; narrator’s turn \
        kept
        """)
    }
  }
}
