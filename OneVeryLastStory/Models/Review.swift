import Foundation

/// What the reviewer sees of a turn: what
/// the player did, the character before it,
/// the saved rolls by label, the draft text
/// and the player's answers. Never the
/// narrator's proposed changes or roll
/// costs: it reads the story for itself.
struct ReviewRequest: Equatable, Sendable {
  let message: String
  let health: Int
  let items: [Stack]
  let rolls: [Roll]
  let text: [String]
  let answers: [String]
}

extension ReviewRequest {
  /// How many questions a reviewer may ask
  /// the player in one turn. After that it
  /// must report, so a turn never waits on
  /// questions for good.
  static let questions = 2

  /// Whether the reviewer may still ask.
  var canAsk: Bool {
    answers.count < Self.questions
  }
}

/// The reviewer's reading of a turn.
enum Review: Equatable, Sendable {
  /// What was spent, used, gained or lost
  /// (none if nothing changed), and the
  /// text that shows it.
  case changes([Effect], evidence: String)
  /// A question for the player, about a
  /// fact no roll settled.
  case unclear(String)
}

/// Reads a finished turn's text for what it
/// changed, before the turn is saved. It
/// has no tools and can't write the save.
protocol Reviewer: Sendable {
  func review(
    _ request: ReviewRequest
  ) async throws -> Review
}

/// The narrator's answer to a mismatch: the
/// changes to stage in place of its own (a
/// roll's cost stays as it was), and the
/// text.
struct Correction: Equatable, Sendable {
  let effects: [Effect]
  let text: [String]
  /// Where each roll now goes in `text`
  /// (`Roll.after`), in order, if the text
  /// moved them; `nil` keeps them.
  var places: [Int]?

  /// The turn as the narrator wrote it.
  static func keeping(
    _ context: TurnContext
  ) -> Self {
    let pending = context.pending
    return Self(
      effects: pending.stages
        .filter { !$0.isCost }
        .flatMap(\.effects),
      text: pending.draft?.text ?? []
    )
  }
}

extension Save {
  /// Whether `reviewed` leaves the save
  /// holding what `proposed` does, by the
  /// ledger's rules (a heal stops at full
  /// health; items match by exact name, in
  /// any order). Where things are doesn't
  /// count: the story places them, and
  /// either reading's `move` is left out.
  /// Changes the ledger refuses never
  /// agree.
  func agrees(
    _ reviewed: [Effect],
    with proposed: [Effect]
  ) -> Bool {
    let ours = try? applying(
      proposed.filter(\.counts)
    )
    let theirs = try? applying(
      reviewed.filter(\.counts)
    )
    guard let ours, let theirs else {
      return false
    }
    return ours.health == theirs.health
      && ours.stock == theirs.stock
  }

  /// How many of each item, by name.
  private var stock: [String: Int] {
    Dictionary(
      items.map { ($0.item, $0.count) },
      uniquingKeysWith: +
    )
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

extension Effect {
  /// Whether it changes what the character
  /// has or their health (`move` only
  /// moves things).
  var counts: Bool {
    if case .move = self {
      return false
    }
    return true
  }
}
