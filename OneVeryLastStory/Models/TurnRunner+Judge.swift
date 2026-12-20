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
  /// them if the ledger takes them, its
  /// companions' changes and the
  /// character's pools and skills always.
  /// The
  /// review's own moves are ignored, as in
  /// agreement. A companion's cost stays
  /// paid as staged: the review doesn't
  /// read companions' things. `nil` if the
  /// reading would split a hand-over
  /// (`halves`), lacks a
  /// cost, the order of costs or the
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
    guard !halves(read, pending, save) else {
      return nil
    }
    for cost in costs where cost.counts {
      guard let hit = own.firstIndex(
        of: cost
      ) else { return nil }
      own.remove(at: hit)
    }
    // What only places things or is a
    // companion's, apart from costs (they
    // stay staged as they are).
    let moves = pending.stages
      .filter { !$0.isCost }
      .flatMap(\.effects)
      .filter { !$0.counts }
    // Placing may be dropped if the
    // ledger refuses it (no bell to hold);
    // a companion's changes and the
    // character's pools and skills never
    // are, so a hand-over keeps both
    // sides and what was spent stays
    // spent.
    let firm = moves.filter {
      !$0.isPlacing
    }
    for fixed in [
      own + moves, own + firm,
    ] {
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

  /// Whether `read` would leave the
  /// character with a different count of
  /// something a companion gains or uses
  /// in this turn than the narrator's
  /// changes do. The two sides of a
  /// hand-over are staged together, and
  /// the review reads only the
  /// character's: taking its count for
  /// one side would keep the narrator's
  /// for the other, and make or lose
  /// items between them.
  static func halves(
    _ read: [Effect],
    _ pending: Pending,
    _ save: Save
  ) -> Bool {
    let shared = pending.effects
      .compactMap(\.traded)
    let told = try? save.applying(
      pending.effects.filter(\.counts)
    )
    let seen = try? save.applying(
      read.filter(\.counts)
    )
    return shared.contains {
      told?.count(of: $0)
        != seen?.count(of: $0)
    }
  }
}
