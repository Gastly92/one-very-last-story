extension TurnRunner {
  /// Settles a turn the narrator and the
  /// review still read differently, so it
  /// never waits on the player: the judge
  /// picks a reading, and the turn is
  /// committed with the narrator's text and
  /// rolls. The review's changes replace the
  /// narrator's only where they keep the
  /// rolls' costs and the ledger takes them;
  /// otherwise, or if the judge's answer
  /// can't be used, the narrator's stand.
  /// If no answer came (offline, usage),
  /// nothing is saved, so trying again asks
  /// again.
  func rule(
    _ dispute: Dispute,
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws {
    let ruling: Ruling
    do {
      ruling = try await reviewer.judge(
        dispute
      )
    } catch is ToolError, is ReviewError {
      ruling = .narrator
    }
    guard campaign.save == save else {
      throw TurnError.stale
    }
    let kept = ruling == .review
      ? Self.staging(
        dispute.read, of: pending, save
      ) : nil
    try commit(
      draft,
      of: kept ?? pending,
      save,
      in: campaign
    )
  }

  /// `pending` with the review's changes
  /// (`read`, rolls' costs included) staged
  /// in place of the narrator's, its costs
  /// kept, and the narrator's moves after
  /// them if the ledger takes them. The
  /// review's own moves are ignored, as in
  /// agreement. `nil` if the reading lacks
  /// a cost, the order of costs or the
  /// ledger refuses it, or staged around
  /// the costs it would leave the character
  /// otherwise than the reading does (a
  /// heal capped before a cost, say).
  static func staging(
    _ read: [Effect],
    of pending: Pending,
    _ save: Save
  ) -> Pending? {
    var own = read.filter(\.counts)
    let costs = pending.stages
      .filter(\.isCost)
      .flatMap(\.effects)
    for cost in costs {
      guard let hit = own.firstIndex(
        of: cost
      ) else { return nil }
      own.remove(at: hit)
    }
    let moves = pending.effects.filter {
      !$0.counts
    }
    for fixed in [own + moves, own] {
      guard
        let staged = stages(
          pending.stages, fixed: fixed
        )
      else { return nil }
      var turn = pending
      turn.stages = staged
      let fits = (try? save.applying(
        turn.effects
      )) != nil
      if fits, save.agrees(
        read, with: turn.effects
      ) {
        return turn
      }
    }
    return nil
  }
}
