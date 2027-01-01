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
  /// again. `false` if the turn goes on
  /// (`close`).
  func rule(
    _ dispute: Dispute,
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Bool {
    let began = now()
    let ruling: Ruling?
    do {
      ruling = try await reviewer.judge(
        dispute
      )
    } catch is ToolError, is ReviewError {
      ruling = nil
    }
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var turn = pending
    turn.waited.judge(since(began))
    let kept = ruling == .review
      ? Self.staging(
        dispute.read, of: turn, save
      ) : nil
    return try await close(
      draft,
      of: kept ?? turn,
      save,
      in: campaign,
      as: Self.outcome(
        ruling, staged: kept != nil
      )
    )
  }

  /// How the mark tells a ruling: the
  /// review's reading if it was staged,
  /// the narrator's if the judge chose
  /// it, and otherwise the fallback (no
  /// usable ruling, or a reading that
  /// couldn't be staged).
  static func outcome(
    _ ruling: Ruling?,
    staged: Bool
  ) -> Mark.Outcome {
    if staged {
      return .review
    }
    return ruling == .narrator
      ? .narrator : .fallback
  }

  /// `pending` with the review's changes
  /// (`read`, rolls' costs included) staged
  /// in place of the narrator's, its costs
  /// kept, the layers the narrator gained
  /// or lost where it put them round the
  /// harm (`settling`), and the narrator's
  /// moves after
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
    let flow = pending.stages
      .filter { !$0.isCost }
      .flatMap(\.effects)
    let moves = flow.filter {
      !$0.counts && !$0.reshapes
        || save.isBrief($0)
    }
    guard
      let core = settling(
        own, for: read, of: pending, save
      )
    else { return nil }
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
    for rest in [moves, firm] {
      let fixed = core + rest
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
        && (try? turn.check(on: save)) != nil
      let later = save.later(turn.minutes)
      if fits, later.agrees(
        read, with: turn.effects
      ) {
        return turn
      }
    }
    return nil
  }

  /// The reading's counted changes (`own`,
  /// its costs taken out) with the layers
  /// the narrator gained or lost, in the
  /// order to stage them. Where the
  /// reading's harm and mending do what
  /// the narrator's did, the narrator's
  /// stay as they are, named layers and
  /// all, and only the items are the
  /// reading's. Otherwise the reading's
  /// go between the layers the narrator
  /// changed before its harm and those
  /// after (`framing`); `nil` if that
  /// order can't be told.
  static func settling(
    _ own: [Effect],
    for read: [Effect],
    of pending: Pending,
    _ save: Save
  ) -> [Effect]? {
    let flow = pending.stages
      .filter { !$0.isCost }
      .flatMap(\.effects)
    let told = pending.effects.filter {
      $0.wounds || $0.reshapes
    }
    let same = save.agrees(
      read.filter(\.wounds), with: told
    )
    if same {
      let kept = flow.filter {
        $0.wounds || $0.reshapes
      }
      return kept + own.filter {
        !$0.wounds
      }
    }
    let costly = pending.stages
      .filter(\.isCost)
      .flatMap(\.effects)
      .contains(where: \.wounds)
    let frame = flow.framing(
      around: own, costly: costly
    )
    return frame.map {
      $0.before + own + $0.after
    }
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
