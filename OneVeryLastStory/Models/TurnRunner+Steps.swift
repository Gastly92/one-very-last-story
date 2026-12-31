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
      return try rolling(
        request, turn, staged: staged
      )
    case .search(let frisk):
      return try await search(
        frisk, turn, save, in: campaign
      )
    case let .stage(action, effects):
      return try staging(
        action,
        effects,
        turn,
        staged: staged
      )
    case .finish(let ending):
      let aimed = turn.aiming(
        ending.strikes ?? [], on: staged
      )
      var drafted = aimed.turn
      drafted.draft = try turn.concluding(
        Ending(
          text: turn.told + ending.text,
          suggestions: ending.suggestions,
          scene: ending.scene,
          gist: ending.gist,
          met: ending.met,
          blow: turn.judged(ending.blow),
          strikes: aimed.strikes,
          fallen: ending.fallen
        ),
        on: save
      )
      return drafted
    }
  }

  /// The turn with `request` rolled, a die
  /// for each who tries (its cost, if any,
  /// staged with it), or `nil` if it was
  /// already rolled. The narrator's view of
  /// the play is the turn's first, given
  /// before any die. Its cost is
  /// always paid: changes staged for the
  /// same action don't stand in for it.
  private func rolling(
    _ request: Request,
    _ pending: Pending,
    staged: Save
  ) throws -> Pending? {
    let action = request.action
    guard pending.roll(for: action) == nil
    else { return nil }
    let backed = try request.tries
      .map(staged.backing)
    let play = pending.play(
      or: request.play
    )
    var next = pending
    let cost = request.cost
    if !cost.isEmpty {
      try pending.check(taking: cost)
      _ = try staged.taking(
        cost, for: "the cost of `roll`"
      )
      next.stages.append(
        Stage(
          action: action,
          effects: cost,
          isCost: true
        )
      )
    }
    for (attempt, backing) in zip(
      request.tries, backed
    ) {
      next.rolls.append(
        Roll(
          action: action,
          label: attempt.label,
          target: request.target,
          result: roll(),
          after: next.told.count,
          who: backing.who,
          strength: backing.skill?.name,
          bonus: backing.skill?.bonus,
          play: play == 0 ? nil : play
        )
      )
    }
    return next
  }

  /// The turn with `effects` staged for
  /// `action`, or `nil` if it already has
  /// changes staged.
  private func staging(
    _ action: String,
    _ effects: [Effect],
    _ pending: Pending,
    staged: Save
  ) throws -> Pending? {
    guard !pending.isStaged(action) else {
      return nil
    }
    try pending.check(taking: effects)
    _ = try staged.taking(
      effects, for: "`change`"
    )
    var next = pending
    next.stages.append(
      Stage(action: action, effects: effects)
    )
    return next
  }
}
