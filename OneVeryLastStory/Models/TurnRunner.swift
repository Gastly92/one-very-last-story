import Foundation

/// Why a turn couldn't be played.
enum TurnError: Error, Equatable {
  /// The save can't be read.
  case unreadable
  /// Another turn hasn't finished.
  case busy
  /// The player wrote nothing.
  case empty
  /// There's no turn to finish or discard.
  case noTurn
  /// The save changed since the turn began,
  /// or while the narrator answered.
  case stale
  /// A roll is saved, or a blow told, so it
  /// can't be undone.
  case rolled
  /// The narrator took too many steps.
  case endless
  /// There's no question to answer.
  case noQuestion
  /// The reviewer asked again after the
  /// last question it may ask
  /// (`ReviewRequest.questions`). The turn
  /// stays unfinished, as saved, to finish
  /// or discard.
  case asked
  /// The narrator's last answer asked for
  /// a roll or a change, when it could
  /// only end the turn.
  case overstepped
}

/// Plays turns: asks the narrator for each
/// step, rolls and stages what it asks for,
/// has the reviewer read the finished draft,
/// and commits the turn in one save. Each
/// step is saved before the next, with the
/// words the narrator wrote on the way to
/// it, so a turn cut short resumes with the
/// same rolls, words and draft; a roll that
/// couldn't be saved is never shown. A step
/// the app refuses (a change the ledger
/// won't take, a call the tools don't) is
/// saved as refused and told to the
/// narrator, which goes on from there.
/// Once a turn's patience is spent, the
/// narrator's next answer can only end
/// it (`TurnContext.last`), so the turn
/// still finishes: its review works out
/// what the words changed. If that answer
/// is refused too, the turn stops with
/// why, noted like the rest, and isn't
/// asked again by itself.
@MainActor
struct TurnRunner {
  /// The most steps one turn may take.
  static let limit = 20

  let narrator: any Narrator
  let reviewer: any Reviewer
  let store: any Saving
  /// How many refused steps a turn may
  /// have; the next stops it, with why.
  var patience = 3
  /// The narrator's words as it writes
  /// them, for the screen, until they're
  /// saved with their step.
  var telling = Telling()
  /// Rolls a die of so many sides, for
  /// harm and defense.
  var cast: @MainActor (Int) -> Int
    = Dice.cast
  /// The clock the wait is timed by: one
  /// that only runs forward, whatever the
  /// phone's date is set to.
  var now: @MainActor () -> Moment = {
    .now
  }
  /// The hidden d20 that says when the
  /// Joker stirs: a low one, so never unless
  /// it's given a die.
  var prank: @MainActor () -> Int = { 20 }
  var roll: @MainActor () -> Int = Dice.d20
  var newID: @MainActor () -> String = {
    UUID().uuidString
  }

  /// Runs `work`, and what the screen
  /// should say if it stops (`nil`: it
  /// didn't).
  static func run(
    _ work: @MainActor () async throws
      -> Void
  ) async -> TurnProblem? {
    do {
      try await work()
      return nil
    } catch {
      return TurnProblem(error)
    }
  }

  /// Starts a turn with what the player
  /// wrote, and plays it.
  func play(
    _ message: String,
    in campaign: Campaign
  ) async throws {
    let text = message.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    guard !text.isEmpty else {
      throw TurnError.empty
    }
    var save = try read(campaign)
    guard save.pending == nil else {
      throw TurnError.busy
    }
    save.pending = Pending(
      id: newID(),
      start: save.revision,
      message: text
    )
    try keep(save, in: campaign)
    try await resume(campaign)
  }

  /// Plays the unfinished turn to its end,
  /// reusing the rolls and draft it saved,
  /// or until the reviewer asks the player
  /// something. The narrator gets one try
  /// to correct a draft the reviewer reads
  /// differently. A draft that may have
  /// killed the character waits on the
  /// judge, then goes back to the narrator
  /// to tell how it ends.
  func resume(
    _ campaign: Campaign
  ) async throws {
    // Words not saved with a step are
    // written again when it's played again.
    defer { telling.clear() }
    for _ in 0..<Self.limit {
      var save = try read(campaign)
      guard let pending = save.pending else {
        throw TurnError.noTurn
      }
      guard pending.start == save.revision
      else { throw TurnError.stale }
      guard pending.question == nil else {
        return
      }
      if let draft = pending.draft {
        if let staffed = try await casting(
          pending, draft, save, in: campaign
        ) {
          save.pending = staffed
          try keep(save, in: campaign)
          continue
        }
        let settled = try await end(
          draft,
          of: pending,
          save,
          in: campaign
        )
        guard settled else { continue }
        return
      }
      let next = try await advance(
        pending, save, in: campaign
      )
      guard let next else { continue }
      save.pending = next
      try keep(save, in: campaign)
    }
    throw TurnError.endless
  }

  /// The turn after the narrator's next
  /// step, with the words it wrote on the
  /// way. A step taken already adds only
  /// the wait for it (its words are
  /// dropped; `nil` if it took no time). A
  /// step the app refuses is noted in the
  /// turn for the narrator's next answer,
  /// while the turn has the patience; the
  /// words written with it are dropped,
  /// as they tell what didn't happen.
  private func advance(
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    let staged = try save.applying(
      pending.effects
    )
    let context = TurnContext(
      save: save,
      pending: pending,
      staged: staged,
      telling: telling,
      last: pending.toll != nil
        || patience > 0
        && pending.refused.count >= patience
    )
    let began = now()
    let answer = try await ask(context)
    // The save may have changed while the
    // narrator answered (a discard, or
    // another turn): its answer is stale.
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var timed = pending
    timed.waited.telling += since(began)
    var turn = timed
    turn.told += telling.take()
    do {
      let taken = try await take(
        answer.get(),
        turn,
        save,
        staged: staged,
        in: campaign
      )
      // A step taken already changes
      // nothing, but its wait counts.
      let waited = timed == pending
        ? nil : timed
      return taken ?? waited
    } catch let refused as Refused {
      var noted = timed
      noted.refused.append(refused.note)
      guard
        pending.refused.count < patience
      else {
        // Out of patience: the turn stops,
        // keeping why and the wait.
        var kept = save
        kept.pending = noted
        try keep(kept, in: campaign)
        throw refused.cause
      }
      return noted
    }
  }

  /// The narrator's next step in
  /// `context`, or why the app refuses
  /// it: a call the tools don't take, or
  /// in its last answer, anything but the
  /// turn's end.
  private func ask(
    _ context: TurnContext
  ) async throws -> Result<Step, Refused> {
    do {
      let step = try await narrator
        .next(context)
      guard context.last, !step.isFinish
      else { return .success(step) }
      return .failure(Refused(beyond: step))
    } catch let refused as Refused {
      return .failure(refused)
    } catch let error as ToolError {
      return .failure(Refused(error))
    }
  }

  /// Drops the unfinished turn, if no roll
  /// was saved for it and no blow told
  /// (`Pending.canDrop`).
  func discard(_ campaign: Campaign) throws {
    var save = try read(campaign)
    guard let pending = save.pending else {
      throw TurnError.noTurn
    }
    guard pending.canDrop else {
      throw TurnError.rolled
    }
    save.note(Mishap.dropped)
    save.pending = nil
    try keep(save, in: campaign)
  }

  /// Applies the turn's changes and adds it
  /// to the story, in one save, marked
  /// with how its review came out
  /// (`outcome`). The caller checked the
  /// turn isn't stale. The turn's time
  /// passes with it (`Save.elapse`), and
  /// who lives is settled last
  /// (`Save.reckon`).
  func commit(
    _ ending: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    as outcome: Mark.Outcome
  ) throws {
    var next = try save.hearing(pending)
      .played(pending)
    let shown = next.elapse(
      max(
        pending.minutes, pending.travelled
      ),
      with: try save.spelling(
        pending.effects
      ),
      from: save
    )
    next.log.append(
      Entry(
        id: pending.id,
        message: pending.message,
        rolls: pending.rolls,
        text: ending.text,
        effects: shown,
        gist: ending.gist?.brief,
        mark: pending.mark(outcome),
        hits: pending.toll?.struck,
        downed: next.downed(
          since: save, by: ending
        )
      )
    )
    if let place = pending.strayed,
      place.folded != next.world.spot {
      next.lose(place, with: pending.met)
    }
    next.unfold(after: pending, from: save)
    next.calm(after: pending)
    next.tidy()
    next.journal = next.journal.noting(
      ending.met ?? []
    )
    next.wind(pending.toll?.worn ?? [:])
    next.suggestions = ending.suggestions
    next.scene = ending.scene
    next.pending = nil
    next.revision += 1
    next.reckon(ending, after: pending)
    try keep(next, in: campaign)
  }

  /// Seconds since `start`.
  func since(_ start: Moment) -> Double {
    let parts = start.duration(to: now())
      .components
    let rest = Double(parts.attoseconds)
    return Double(parts.seconds)
      + rest / 1e18
  }

  func read(
    _ campaign: Campaign
  ) throws -> Save {
    guard let save = campaign.save else {
      throw TurnError.unreadable
    }
    return save
  }

  /// Saves `save`. If that fails, the
  /// campaign goes back to what was saved.
  func keep(
    _ save: Save,
    in campaign: Campaign
  ) throws {
    let before = campaign.data
    campaign.keep(save)
    do {
      try store.save()
    } catch {
      campaign.data = before
      throw error
    }
  }
}
