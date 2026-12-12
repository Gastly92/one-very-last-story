import Foundation

/// What the reviewer sees of a turn: what
/// the player did, the character before it,
/// the saved rolls by label, the draft text
/// and the player's answers. Never the
/// narrator's proposed changes or roll
/// costs: it reads the story for itself.
struct ReviewRequest: Equatable, Sendable {
  let message: String
  let gold: Int
  let health: Int
  let items: [Stack]
  let rolls: [Roll]
  let text: [String]
  let answers: [String]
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

/// What a save holds: gold, health, and
/// items by their exact names, as the
/// ledger keeps them.
struct Holdings: Equatable {
  let gold: Int
  let health: Int
  let items: [String: Int]

  init(_ save: Save) {
    gold = save.gold
    health = save.health
    items = Dictionary(
      save.items.map { ($0.item, $0.count) },
      uniquingKeysWith: +
    )
  }

  /// Whether `reviewed` leaves `save`
  /// holding what `proposed` does, by the
  /// ledger's rules (a heal stops at full
  /// health). Changes the ledger refuses
  /// never agree.
  static func agree(
    _ reviewed: [Effect],
    _ proposed: [Effect],
    on save: Save
  ) -> Bool {
    let ours = try? save.applying(proposed)
    let theirs = try? save.applying(reviewed)
    return ours != nil
      && ours.map(Self.init)
        == theirs.map(Self.init)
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
