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

/// Where the narrator's changes and the
/// reviewer's reading differ.
struct Mismatch: Equatable, Sendable {
  let proposed: [Effect]
  let reviewed: [Effect]
  let evidence: String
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

/// What a set of changes adds up to, so two
/// readings of a turn compare by result: two
/// coins spent once each match two at once,
/// and item names ignore case.
struct Net: Equatable {
  private(set) var gold = 0
  private(set) var health = 0
  private(set) var items: [String: Int] = [:]

  init(_ effects: [Effect]) {
    for effect in effects {
      add(effect)
    }
    items = items.filter { $0.value != 0 }
  }

  private mutating func add(
    _ effect: Effect
  ) {
    switch effect {
    case .gainGold(let count):
      gold += count
    case .spendGold(let count):
      gold -= count
    case let .add(item, count):
      items[key(item), default: 0] += count
    case let .use(item, count):
      items[key(item), default: 0] -= count
    case .hurt(let count):
      health -= count
    case .heal(let count):
      health += count
    }
  }

  private func key(
    _ item: String
  ) -> String {
    item.lowercased().trimmingCharacters(
      in: .whitespaces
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
