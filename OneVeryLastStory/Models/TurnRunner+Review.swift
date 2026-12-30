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

  /// Has the reviewer read `draft`, and
  /// the Guardian answer what could hurt
  /// the character, if it hasn't yet for
  /// what they have (`unguarded`). If the
  /// review can't be used, even asked
  /// again, commits the turn as the
  /// narrator told it, so a turn never
  /// sticks on its review. If no answer
  /// came, the turn stops, keeping the
  /// notes of any that couldn't be used
  /// (`consult`). If it
  /// reads the same changes, commits the
  /// turn; if it asks something, saves the
  /// question for the player, unless it has
  /// asked as many as it may: then the turn
  /// stays unfinished, as saved. Either way
  /// the turn is settled (`true`). If it
  /// reads other changes, the narrator may
  /// correct the turn once (`false`: review
  /// it again); after that, or if the
  /// correction can't be used, the judge
  /// settles it (`rule`). It's also `false`
  /// when the judge must rule on the
  /// character's life (`close`).
  func settle(
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Bool {
    let asked = request(draft, save, pending)
    let read = try await consult(
      asked,
      pending.unguarded(draft, on: save),
      of: pending,
      save,
      in: campaign
    )
    var turn = read.turn
    guard let review = read.review else {
      return try await close(
        draft,
        of: turn,
        save,
        in: campaign,
        as: turn.unreadable
      )
    }
    switch review {
    case .unclear(let question):
      guard asked.canAsk else {
        throw TurnError.asked
      }
      var next = save
      turn.question = question
      next.pending = turn
      try keep(next, in: campaign)
      return true
    case let .changes(
      effects, evidence, minutes, wards
    ):
      turn.hear(minutes, wards)
      let dispute = Dispute(
        turn: asked,
        told: turn.effects,
        read: effects.filter {
          !save.isBrief($0)
        },
        evidence: evidence
      )
      return try await resolve(
        dispute,
        draft,
        of: turn,
        save,
        in: campaign
      )
    }
  }

  /// Commits the turn if the review reads
  /// what it changed the same way, by the
  /// ledger's rules (`true`); else has the
  /// narrator correct it once (`false`:
  /// review it again), and once that's
  /// spent, the judge settles it (`true`).
  private func resolve(
    _ dispute: Dispute,
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Bool {
    if save.later(pending.minutes).agrees(
      dispute.read, with: pending.effects
    ) {
      return try await close(
        draft,
        of: pending,
        save,
        in: campaign,
        as: pending.agreement
      )
    }
    guard !pending.corrected else {
      return try await rule(
        dispute,
        draft,
        of: pending,
        save,
        in: campaign
      )
    }
    return try await correct(
      dispute,
      draft,
      of: pending,
      save,
      in: campaign
    )
  }

  /// Asks the narrator to correct the turn,
  /// and saves its changes and text
  /// (`false`: review it again). The rolls
  /// and their costs stay as saved (the
  /// text may move where rolls show). If
  /// its answer can't be used (a bad tool
  /// call, changes the ledger or the order
  /// of costs refuses), its one try is
  /// spent, saved as drafted, and the judge
  /// settles the turn (`true`). If no
  /// answer came (offline, usage), nothing
  /// is saved, so trying again asks again.
  private func correct(
    _ dispute: Dispute,
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Bool {
    let context = TurnContext(
      save: save,
      pending: pending,
      staged: try save.applying(
        pending.effects
      ),
      telling: telling
    )
    let began = now()
    let correction: Correction?
    do {
      correction = try await narrator
        .reconcile(
          context,
          reviewed: dispute.read,
          evidence: dispute.evidence
        )
    } catch is ToolError, is ReviewError {
      correction = nil
    }
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var spent = pending
    spent.corrected = true
    spent.waited.reviewing += since(began)
    var next = spent
    var usable = false
    if let correction {
      usable = Self.apply(
        correction, to: &next, draft
      ) && (try? save.applying(next.effects))
        != nil
    }
    next.revise(spent, draft, used: usable)
    var saved = save
    saved.pending = usable ? next : spent
    try keep(saved, in: campaign)
    guard !usable else {
      return false
    }
    return try await rule(
      dispute,
      draft,
      of: spent,
      saved,
      in: campaign
    )
  }

  /// `turn` with `correction`'s changes,
  /// text and roll places, if the order of
  /// costs allows its changes.
  private static func apply(
    _ correction: Correction,
    to turn: inout Pending,
    _ draft: Ending
  ) -> Bool {
    guard
      let staged = stages(
        turn.stages,
        fixed: correction.effects
      )
    else { return false }
    turn.stages = staged
    let places = correction.places ?? []
    for (slot, place) in zip(
      turn.rolls.indices, places
    ) {
      turn.rolls[slot].after = place
    }
    turn.draft = Ending(
      text: correction.text,
      suggestions: draft.suggestions,
      scene: draft.scene,
      gist: correction.gist ?? draft.gist,
      met: correction.met ?? draft.met,
      blow: draft.blow,
      strikes: draft.strikes
    )
    return true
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
  /// unclear: `nil`.
  static func stages(
    _ stages: [Stage],
    fixed effects: [Effect]
  ) -> [Stage]? {
    let own = stages.filter { !$0.isCost }
    if own.flatMap(\.effects) == effects {
      return stages
    }
    let split = stages.indices.contains {
      Self.splits(stages, at: $0)
    }
    guard !split else {
      return nil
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
      layers: save.layers,
      items: save.items,
      rolls: pending.rolls,
      text: draft.text,
      answers: pending.answers,
      party: save.party,
      conditions: save.conditions,
      blow: draft.blow?.what,
      upkeep: save.upkeep,
      pools: save.pools,
      untimed: save.untimed,
      foes: draft.targets(
        on: (try? save.applying(
          pending.effects
        )) ?? save,
        allied: false
      )
    )
  }
}

private extension Pending {
  /// Notes the Keeper's minutes, and its
  /// defenses for those hurt.
  mutating func hear(
    _ time: Int,
    _ defenses: [Ward]
  ) {
    minutes = time.held(to: Upkeep.spans)
    wards = defenses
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
