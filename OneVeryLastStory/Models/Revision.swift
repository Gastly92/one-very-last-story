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
  /// with the text of `draft`), and what
  /// it changed.
  mutating func revise(
    _ old: Pending,
    _ draft: Ending,
    used: Bool
  ) {
    fixed = used && self != old
    guard fixed else {
      return
    }
    revised = Revision(
      changes: effects != old.effects,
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
      String(localized: "Review agreed")
    case .corrected:
      String(localized: """
        Review disagreed; narrator revised \
        the turn; review agreed
        """)
    case .reread:
      String(localized: """
        Review disagreed; agreed on a \
        second look at the same turn
        """)
    case .narrator:
      String(localized: """
        Review disagreed; judge kept the \
        narrator’s changes
        """)
    case .fallback:
      String(localized: """
        Review disagreed; judge couldn’t \
        rule; narrator’s changes kept
        """)
    case .review:
      String(localized: """
        Review disagreed; judge took the \
        review’s changes
        """)
    case .unread:
      String(localized: """
        Review couldn’t be read; \
        narrator’s changes kept unreviewed
        """)
    case .lapsed:
      String(localized: """
        Review disagreed; second review \
        couldn’t be read; narrator’s turn \
        kept
        """)
    }
  }
}
