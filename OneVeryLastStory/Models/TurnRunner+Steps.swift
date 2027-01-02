/// Taking the narrator's steps.
extension TurnRunner {
  /// The turn after `step`, or `nil` if it
  /// was taken already.
  func take(
    _ step: Step,
    _ turn: Pending,
    _ save: Save,
    staged: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    switch step {
    case .roll(let request):
      return try await touching(
        Stage(
          action: request.action,
          effects: request.cost
            + request.leaving(on: staged)
        ),
        turn,
        save,
        in: campaign
      ) {
        try rolling(
          request,
          $0,
          on: save
        )
      }
    case .travel(let trip):
      return try await going(
        trip, turn, save, in: campaign
      )
    case .game(let bid):
      return try await game(
        bid, turn, save, in: campaign
      )
    case .search(let frisk):
      return try await search(
        frisk, turn, save, in: campaign
      )
    case let .stage(action, effects, paid):
      return try await touching(
        Stage(
          action: action, effects: effects
        ),
        turn,
        save,
        in: campaign
      ) {
        var next = try staging(
          action, effects, $0, on: save
        )
        next?.paid += paid
        return next
      }
    case .finish(let ending):
      return try drafting(
        ending, turn, save, staged: staged
      )
    }
  }

  /// The turn ending as `ending` says, on
  /// the harm it can still do.
  private func drafting(
    _ ending: Ending,
    _ turn: Pending,
    _ save: Save,
    staged: Save
  ) throws -> Pending {
    let harm = turn.landing(ending)
    let aimed = turn.aiming(
      harm.others, on: staged
    )
    var drafted = aimed.turn
    drafted.draft = try turn.concluding(
      Ending(
        text: turn.told + ending.text,
        suggestions: ending.suggestions,
        scene: ending.scene,
        gist: ending.gist,
        met: ending.met,
        blow: harm.own,
        strikes: aimed.strikes,
        fallen: ending.fallen
      ),
      on: save
    )
    return drafted
  }

  /// The turn with `request` rolled
  /// (`dice`), its cost, if any, staged with
  /// it, and what was shot or thrown come
  /// down, or
  /// `nil` if it was already rolled. Its
  /// cost is always paid: changes staged for
  /// the same action don't stand in for it.
  private func rolling(
    _ request: Request,
    _ pending: Pending,
    on save: Save
  ) throws -> Pending? {
    let action = request.action
    guard pending.roll(for: action) == nil
    else { return nil }
    let staged = try save.applying(
      pending.effects
    )
    let backed = try request.tries
      .map(staged.backing)
    let cost = request.cost
    if !cost.isEmpty {
      try pending.check(
        on: save, taking: cost
      )
    }
    let paid = try staged.taking(
      cost, for: "the cost of `roll`"
    )
    var rolls = dice(
      request, backed, pending
    )
    let landed = paid.landing(
      request, rolls, cast: cast
    )
    rolls[0].broke = landed.broken
    var next = pending
    next.rolls += rolls
    if !cost.isEmpty {
      next.stages.append(
        Stage(
          action: action,
          effects: cost + landed.effects,
          isCost: true
        )
      )
    }
    return next
  }

  /// A die for each who tries `request`,
  /// with the skill each leans on
  /// (`backed`). The narrator's view of the
  /// play is the turn's first, given before
  /// any die.
  private func dice(
    _ request: Request,
    _ backed: [
      (who: String?, skill: Trait?)
    ],
    _ pending: Pending
  ) -> [Roll] {
    let play = pending.play(
      or: request.play
    )
    return zip(request.tries, backed)
      .map { attempt, backing in
        Roll(
          action: request.action,
          label: attempt.label,
          target: request.target,
          result: roll(),
          after: pending.told.count,
          who: backing.who,
          strength: backing.skill?.name,
          bonus: backing.skill?.bonus,
          play: play == 0 ? nil : play
        )
      }
  }

  /// The turn with `effects` staged for
  /// `action`, or `nil` if it already has
  /// changes staged. What it notes of the
  /// place, or does about a quest, stands,
  /// whatever becomes of the rest.
  private func staging(
    _ action: String,
    _ effects: [Effect],
    _ pending: Pending,
    on save: Save
  ) throws -> Pending? {
    guard !pending.isStaged(action) else {
      return nil
    }
    var next = pending
    let deeds = effects.filter(\.isDeed)
    _ = try save.applying(pending.effects)
      .taking(deeds, for: "`change`")
    let notes = effects.filter(\.isInner)
      + deeds
    if !notes.isEmpty {
      next.meet(notes, for: action)
    }
    let own = effects.filter {
      !$0.isInner && !$0.isDeed
    }
    try pending.check(on: save, taking: own)
    _ = try save.applying(next.effects)
      .taking(own, for: "`change`")
    next.stages.append(
      Stage(action: action, effects: own)
    )
    return next
  }
}
