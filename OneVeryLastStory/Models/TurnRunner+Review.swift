import Foundation

extension TurnRunner {
  /// What the player sent: an answer if the
  /// reviewer asked something, else a turn.
  func submit(
    _ text: String,
    in campaign: Campaign
  ) async throws {
    let asked = campaign.save?.pending?
      .question != nil
    if asked {
      try await answer(text, in: campaign)
    } else {
      try await play(text, in: campaign)
    }
  }

  /// Answers the reviewer's question with
  /// what the player wrote, and carries on.
  func answer(
    _ text: String,
    in campaign: Campaign
  ) async throws {
    let answer = text.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    guard !answer.isEmpty else {
      throw TurnError.empty
    }
    var save = try read(campaign)
    guard var pending = save.pending,
      pending.question != nil
    else { throw TurnError.noQuestion }
    pending.answers.append(answer)
    pending.question = nil
    save.pending = pending
    try keep(save, in: campaign)
    try await resume(campaign)
  }

  /// Has the reviewer read `draft`. If it
  /// reads the same changes, commits the
  /// turn; if it asks something, saves the
  /// question for the player, unless it has
  /// asked as many as it may: then the turn
  /// stays unfinished, as saved. Either way
  /// the turn is settled (`true`). If it
  /// reads other changes, the narrator may
  /// correct the turn once (`false`: review
  /// it again); after that it's disputed.
  func settle(
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Bool {
    let asked = request(draft, save, pending)
    let review = try await reviewer.review(
      asked
    )
    guard campaign.save == save else {
      throw TurnError.stale
    }
    switch review {
    case .unclear(let question):
      guard asked.canAsk else {
        throw TurnError.asked
      }
      var next = save
      next.pending?.question = question
      try keep(next, in: campaign)
      return true
    case let .changes(effects, evidence):
      let agreed = save.agrees(
        effects, with: pending.effects
      )
      if agreed {
        try commit(
          draft,
          of: pending,
          save,
          in: campaign
        )
        return true
      }
      guard !pending.corrected else {
        throw TurnError.disputed
      }
      try await correct(
        draft,
        TurnContext(
          save: save,
          pending: pending,
          staged: try save.applying(
            pending.effects
          ),
          telling: telling
        ),
        reviewed: effects,
        evidence: evidence,
        in: campaign
      )
      return false
    }
  }

  /// Asks the narrator to correct the turn,
  /// and saves its changes and text. The
  /// rolls and their costs stay as saved.
  private func correct(
    _ draft: Ending,
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String,
    in campaign: Campaign
  ) async throws {
    let correction = try await narrator
      .reconcile(
        context,
        reviewed: reviewed,
        evidence: evidence
      )
    let save = context.save
    let pending = context.pending
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var next = pending
    next.stages = try Self.stages(
      pending.stages,
      fixed: correction.effects
    )
    next.corrected = true
    _ = try save.applying(next.effects)
    next.draft = Ending(
      text: correction.text,
      suggestions: draft.suggestions,
      scene: draft.scene
    )
    var saved = save
    saved.pending = next
    try keep(saved, in: campaign)
  }

  /// The turn's stages with the narrator's
  /// changes replaced by `effects`. The same
  /// changes keep their stages. Others are
  /// staged where its first change was, roll
  /// costs keeping their order around them
  /// (a cost paid with something picked up
  /// earlier still comes after it). If its
  /// changes sit on both sides of a cost,
  /// where new ones go is unclear, so the
  /// correction is refused.
  static func stages(
    _ stages: [Stage],
    fixed effects: [Effect]
  ) throws -> [Stage] {
    let own = stages.filter { !$0.isCost }
    if own.flatMap(\.effects) == effects {
      return stages
    }
    let split = stages.indices.contains {
      Self.splits(stages, at: $0)
    }
    guard !split else {
      throw TurnError.disputed
    }
    let costs = stages.filter(\.isCost)
    let first = stages.firstIndex {
      !$0.isCost
    } ?? stages.count
    let fix = effects.isEmpty ? [] : [
      Stage(
        action: "correction",
        effects: effects
      ),
    ]
    return Array(costs.prefix(first)) + fix
      + costs.dropFirst(first)
  }

  /// Whether `slot` is a roll cost with the
  /// narrator's changes on both sides.
  private static func splits(
    _ stages: [Stage],
    at slot: Int
  ) -> Bool {
    stages[slot].isCost
      && stages[..<slot].contains {
        !$0.isCost
      }
      && stages[slot...].contains {
        !$0.isCost
      }
  }

  /// What the reviewer gets: no proposals,
  /// receipts or roll costs.
  private func request(
    _ draft: Ending,
    _ save: Save,
    _ pending: Pending
  ) -> ReviewRequest {
    ReviewRequest(
      message: pending.message,
      gold: save.gold,
      health: save.health,
      items: save.items,
      rolls: pending.rolls,
      text: draft.text,
      answers: pending.answers
    )
  }
}
