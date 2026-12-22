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
  /// The character's companions and what
  /// they carry, before the turn.
  var party: [Companion] = []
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

  /// Settles a turn the narrator's
  /// correction didn't: a fresh reading
  /// picks the narrator's changes or the
  /// review's, so the player never has to.
  func judge(
    _ dispute: Dispute
  ) async throws -> Ruling
}

extension Reviewer {
  /// Keeps the narrator's changes: the
  /// sample's, and any reviewer that
  /// doesn't judge.
  func judge(_: Dispute) -> Ruling {
    .narrator
  }
}

/// What the judge sees of a turn the
/// narrator and the review still read
/// differently: the turn as the reviewer
/// saw it, both readings (each with the
/// rolls' costs) and the review's evidence.
struct Dispute: Equatable, Sendable {
  let turn: ReviewRequest
  let told: [Effect]
  let read: [Effect]
  let evidence: String
}

/// Whose changes the judge keeps.
enum Ruling: Equatable, Sendable {
  case narrator, review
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
  /// The turn's summary, if the correction
  /// changes it; `nil` keeps the draft's.
  var gist: String?
  /// The turn's journal entries, if the
  /// correction changes them (none drops
  /// them); `nil` keeps the draft's.
  var met: [Figure]?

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
  /// ledger's rules (mending stops at
  /// whole; items match by exact name, in
  /// any order). Harm and mending count
  /// by how much is left in all the
  /// layers together, whichever layer the
  /// narrator named. Where things are
  /// doesn't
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
        .map(\.tallied)
    )
    let theirs = try? applying(
      reviewed.filter(\.counts)
        .map(\.tallied)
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
  /// has or how much harm they can still
  /// take (`move` only moves things,
  /// companions' things are their own,
  /// and a layer gained or lost is the
  /// narrator's alone).
  var counts: Bool {
    switch self {
    case .add, .use, .hurt, .heal:
      true
    case .layer(let cover):
      cover.tally != nil
    case .move, .join, .leave, .ally,
      .power, .detail, .limit:
      false
    }
  }

  /// The change as the review counts it:
  /// harm or mending to a named layer as
  /// that much to the character.
  var tallied: Self {
    guard case .layer(let cover) = self
    else { return self }
    return cover.tally ?? self
  }
}
