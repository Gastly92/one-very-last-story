/// Taking the narrator's steps.
extension TurnRunner {
  /// The turn after `step`, or `nil` if it
  /// was taken already.
  func take(
    _ step: Step,
    _ turn: Pending,
    staged: Save
  ) throws -> Pending? {
    switch step {
    case .roll(let request):
      return try rolling(
        request, turn, staged: staged
      )
    case let .stage(action, effects):
      return try staging(
        action,
        effects,
        turn,
        staged: staged
      )
    case .finish(let ending):
      var drafted = turn
      drafted.draft = Ending(
        text: turn.told + ending.text,
        suggestions: ending.suggestions,
        scene: ending.scene,
        gist: ending.gist,
        met: ending.met
      )
      return drafted
    }
  }

  /// The turn with `request` rolled (its
  /// cost, if any, staged with it), or `nil`
  /// if it was already rolled. Its cost is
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
    var next = pending
    let cost = request.cost
    if !cost.isEmpty {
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
    next.rolls.append(
      Roll(
        action: action,
        label: request.label,
        target: request.target,
        result: roll(),
        after: next.told.count
      )
    )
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
