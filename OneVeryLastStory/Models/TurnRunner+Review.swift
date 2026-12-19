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
  /// rolls and their costs stay as saved
  /// (the text may move where rolls show).
  /// If its answer can't be used (a bad
  /// tool call, changes the ledger or the
  /// order of costs refuses), its one try
  /// is spent: the turn stays as drafted,
  /// and it's disputed. If no answer came
  /// (offline, usage), nothing is saved,
  /// so trying again asks again.
  private func correct(
    _ draft: Ending,
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String,
    in campaign: Campaign
  ) async throws {
    let correction: Correction?
    do {
      correction = try await narrator
        .reconcile(
          context,
          reviewed: reviewed,
          evidence: evidence
        )
    } catch is ToolError, is ReviewError {
      correction = nil
    }
    let save = context.save
    let pending = context.pending
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var next = pending
    next.corrected = true
    var saved = save
    do {
      guard let correction else {
        throw TurnError.disputed
      }
      try Self.apply(
        correction, to: &next, draft
      )
      _ = try save.applying(next.effects)
    } catch {
      var spent = pending
      spent.corrected = true
      saved.pending = spent
      try keep(saved, in: campaign)
      throw TurnError.disputed
    }
    saved.pending = next
    try keep(saved, in: campaign)
  }

  /// `turn` with `correction`'s changes,
  /// text and roll places.
  private static func apply(
    _ correction: Correction,
    to turn: inout Pending,
    _ draft: Ending
  ) throws {
    turn.stages = try stages(
      turn.stages,
      fixed: correction.effects
    )
    let places = correction.places ?? []
    for (slot, place) in zip(
      turn.rolls.indices, places
    ) {
      turn.rolls[slot].after = place
    }
    turn.draft = Ending(
      text: correction.text,
      suggestions: draft.suggestions,
      scene: draft.scene
    )
  }

  /// The turn's stages with the narrator's
  /// changes replaced by `effects`. The same
  /// changes keep their stages. Otherwise
  /// the new ones are staged where its first
  /// change to what the character has was,
  /// roll costs keeping their order around
  /// them (a cost paid with something
  /// picked up earlier still comes after
  /// it). Stages before that which only
  /// place things stay (their moves aren't
  /// staged again); later ones go, their
  /// moves left in the new changes' order.
  /// If what it changes sits on both sides
  /// of a cost, where new changes go is
  /// unclear, so the correction is refused.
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
    let first = stages.firstIndex(
      where: \.changes
    ) ?? stages.firstIndex {
      !$0.isCost
    } ?? stages.count
    let before = stages[..<first]
    let kept = before.filter(\.stays)
      + stages[first...].filter(\.isCost)
    var fix = effects
    for move in before.flatMap(\.moves) {
      if let hit = fix.firstIndex(of: move) {
        fix.remove(at: hit)
      }
    }
    let slot = before.filter(\.stays).count
    var result = kept
    if !fix.isEmpty {
      result.insert(
        Stage(
          action: "correction",
          effects: fix
        ),
        at: slot
      )
    }
    return result
  }

  /// Whether `slot` is a roll cost with
  /// changes by the narrator on both sides.
  private static func splits(
    _ stages: [Stage],
    at slot: Int
  ) -> Bool {
    stages[slot].isCost
      && stages[..<slot].contains(
        where: \.changes
      )
      && stages[slot...].contains(
        where: \.changes
      )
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
      health: save.health,
      items: save.items,
      rolls: pending.rolls,
      text: draft.text,
      answers: pending.answers
    )
  }
}

private extension Stage {
  /// The narrator's, changing what the
  /// character has or their health.
  var changes: Bool {
    !isCost
      && effects.contains(where: \.counts)
  }

  /// A roll cost, or the narrator's placing
  /// of things alone: kept in a correction.
  var stays: Bool {
    isCost || !(effects.isEmpty || changes)
  }

  /// What a placing stage moves.
  var moves: [Effect] {
    isCost ? [] : effects
  }
}
