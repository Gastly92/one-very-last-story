import Foundation

/// What a story was written from (since
/// 0.19.0): the player's idea, or, for a
/// surprise, what the app drew for it.
struct Pitch: Codable, Equatable, Sendable {
  /// The player's words; `nil`: a surprise.
  var idea: String?
  /// What was drawn for a surprise, if the
  /// writer used any (`Spark`).
  var drawn: [String] = []

  /// What it was, as a heading.
  var title: String {
    idea == nil
      ? String(localized: "A surprise")
      : String(localized: "Your idea")
  }

  /// The idea, or each thing drawn.
  var lines: [String] {
    idea.map { [$0] } ?? drawn
  }
}

extension Spark {
  /// Each thing it drew.
  var drawn: [String] {
    [kind, place, hero, trouble]
  }
}

extension ChatGPT {
  /// What the writer is asked when the
  /// player wants a surprise: an adventure
  /// from what the app drew, so each one
  /// differs.
  static func surprise(
    _ spark: Spark
  ) -> String {
    """
    The player gave no idea: surprise \
    them. So that no two surprises are \
    alike, the app drew these at random: \
    \(spark.kind), \(spark.place), about \
    \(spark.hero), with \(spark.trouble). \
    Invent the adventure from them. Take \
    them loosely: change one that won't \
    fit the rest, and make everything \
    else your own, far from your usual \
    choices.
    """
  }
}

extension Campaign {
  /// The longest title kept, in characters.
  static let titleLength = 80

  /// Calls the story `name`, trimmed; a
  /// blank one changes nothing.
  func rename(_ name: String) {
    title = name.filled(Self.titleLength)
      ?? title
  }
}
