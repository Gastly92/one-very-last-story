/// The harm a turn ends on: the Guardian's
/// answer, the dice, and the judge's ruling
/// on a character with nothing left.
extension TurnRunner {
  /// What asking the Guardian gave: its
  /// answer (none asked for, `nil`), a note
  /// of each that couldn't be used, the
  /// wait, and the failure if no answer
  /// came (offline, usage).
  struct Shelter {
    var guarding: Guarding?
    var sight: Peril.Sight?
    var notes: [String] = []
    var wait: Double?
    var failure: (any Error)?
  }

  /// Asks the Guardian about `peril`, if
  /// there's any, again while its answer
  /// can't be used (`readings`): after
  /// that, nothing hurts the character.
  func shielded(
    _ peril: Peril?
  ) async -> Shelter {
    var shelter = Shelter()
    guard let peril else {
      return shelter
    }
    let began = now()
    shelter.sight = peril.sight
    while shelter.guarding == nil {
      do {
        let answer = try await reviewer
          .guarding(peril)
        if let problem = peril.problem(
          with: answer
        ) {
          throw Refused(guarding: problem)
        }
        shelter.guarding = answer
      } catch let refused as Refused {
        shelter.notes.append(refused.note)
        if shelter.notes.count
          >= Self.readings {
          shelter.guarding = Guarding.unread
        }
      } catch {
        shelter.failure = error
        break
      }
    }
    shelter.wait = since(began)
    return shelter
  }

  /// Ends the turn drafted as `draft`: has
  /// it read (`settle`), or once its harm
  /// is rolled and may have killed the
  /// character, has the judge rule and the
  /// narrator tell the end (`false`: the
  /// turn goes on), then commits it.
  func end(
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Bool {
    guard let toll = pending.toll else {
      return try await settle(
        draft,
        of: pending,
        save,
        in: campaign
      )
    }
    guard toll.fate == nil else {
      try commit(
        draft,
        of: pending,
        save,
        in: campaign,
        as: toll.outcome
      )
      return true
    }
    try await sentence(
      draft,
      of: pending,
      save,
      in: campaign
    )
    return false
  }

  /// Rolls the turn's harm, once, and
  /// commits it, all in one save (`true`);
  /// if it leaves the character with
  /// nothing, saves the dice instead, for
  /// the judge to rule on (`false`). If the
  /// judge's reading changed what the
  /// character has since the Guardian
  /// answered, it's asked again first; with
  /// no answer, nothing is saved, so trying
  /// again asks again. A blow meant to end a
  /// foe outright that the Keeper read
  /// otherwise goes to the judge before any
  /// die (`contested`). No one comes back
  /// unread (`witnessed`).
  func close(
    _ told: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    as outcome: Mark.Outcome
  ) async throws -> Bool {
    var ready = try witnessed(
      pending,
      save,
      in: campaign,
      as: outcome
    )
    let draft = try await contested(
      told, of: &ready, save
    )
    let shelter = await shielded(
      ready.unguarded(draft, on: save)
    )
    if let failure = shelter.failure {
      throw failure
    }
    guard campaign.save == save else {
      throw TurnError.stale
    }
    ready.add(shelter)
    let weighed = try ready.weighing(
      draft,
      on: save,
      as: outcome,
      cast: cast
    )
    guard weighed.fatal else {
      try commit(
        draft,
        of: weighed.turn,
        save,
        in: campaign,
        as: outcome
      )
      return true
    }
    var next = save
    next.pending = weighed.turn
    try keep(next, in: campaign)
    return false
  }

  /// `pending` without a return that came
  /// too late. One in time needs the
  /// Keeper's reading, and the judge's
  /// ruling if they read it otherwise: if
  /// either couldn't be used, the turn is
  /// kept, to try again.
  private func witnessed(
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    as outcome: Mark.Outcome
  ) throws -> Pending {
    let turn = pending.punctual(on: save)
    guard !outcome.isBlind || !turn.effects
      .contains(where: \.isReturn)
    else {
      var next = save
      next.pending = turn
      try keep(next, in: campaign)
      throw ReviewError.noCall
    }
    return turn
  }

  /// Has the judge rule on the harm that
  /// ended `draft`, and saves the ruling.
  /// If its answer can't be used, even
  /// asked again, or none came, nobody
  /// dies: the turn is kept, to try again.
  private func sentence(
    _ draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws {
    let trial = Trial(
      save: save,
      message: pending.message,
      text: draft.text,
      hits: pending.toll?.hits ?? [],
      plea: pending.guarded?.plea ?? "",
      way: pending.way,
      jest: pending.jest ?? Jest()
    )
    guard pending.jest != nil else {
      try await jest(
        pending, trial, save, in: campaign
      )
      return
    }
    var turn = pending
    let began = now()
    var failure: (any Error)?
    for _ in 0..<Self.readings {
      do {
        let fate = try await reviewer
          .sentence(trial)
        turn.sentence(fate, draft, on: save)
        failure = nil
        break
      } catch let refused as Refused {
        turn.refused.append(refused.note)
        failure = refused.cause
      }
    }
    guard campaign.save == save else {
      throw TurnError.stale
    }
    turn.waited.judge(since(began))
    var next = save
    next.pending = turn
    try keep(next, in: campaign)
    if let failure {
      throw failure
    }
  }

  /// Gives the Joker its chance before the
  /// judge hears `trial`, if a hidden roll
  /// says so, and saves it: however often
  /// the judge is asked, it has only one.
  private func jest(
    _ pending: Pending,
    _ trial: Trial,
    _ save: Save,
    in campaign: Campaign
  ) async throws {
    var turn = pending
    turn.jest = Jest()
    if prank() <= Jest.odds {
      let began = now()
      turn.jest = await jested(trial)
      turn.waited.joke(since(began))
    }
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var next = save
    next.pending = turn
    try keep(next, in: campaign)
  }
}

extension Pending {
  /// Adds what asking the Guardian gave.
  mutating func add(
    _ shelter: TurnRunner.Shelter
  ) {
    refused += shelter.notes
    if let answer = shelter.guarding {
      guarded = answer
      sighted = shelter.sight
    }
    if let wait = shelter.wait {
      waited.guarding = wait
        + (waited.guarding ?? 0)
    }
  }
}

extension Refused {
  /// A Guardian's answer that doesn't fit
  /// the character, and why.
  init(guarding why: String) {
    self.init(
      note: "the Guardian's answer: \(why)",
      cause: ReviewError.noCall
    )
  }
}
