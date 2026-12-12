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
  /// A roll is saved, so it can't be undone.
  case rolled
  /// The narrator took too many steps.
  case endless
  /// The narrator and the reviewer still
  /// disagree after one correction.
  case disputed
  /// There's no question to answer.
  case noQuestion
}

/// What the screen says when a turn stops.
enum TurnProblem: Equatable {
  /// Something failed: try again.
  case failed
  /// The narrator and the reviewer still
  /// disagree about what changed.
  case disputed

  init(_ error: any Error) {
    let disputed = error as? TurnError
      == .disputed
    self = disputed ? .disputed : .failed
  }
}

/// Plays turns: asks the narrator for each
/// step, rolls and stages what it asks for,
/// has the reviewer read the finished draft,
/// and commits the turn in one save. Each
/// step is saved before the next, so a turn
/// cut short resumes with the same rolls and
/// draft; a roll that couldn't be saved is
/// never shown.
@MainActor
struct TurnRunner {
  /// The most steps one turn may take.
  static let limit = 20

  let narrator: any Narrator
  let reviewer: any Reviewer
  let store: any Saving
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
  /// differently.
  func resume(
    _ campaign: Campaign
  ) async throws {
    var corrected = false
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
        let settled = try await settle(
          draft,
          of: pending,
          save,
          corrected: &corrected,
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
  /// step, or `nil` if that step was taken
  /// already.
  private func advance(
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    let staged = try save.applying(
      pending.effects
    )
    let step = try await narrator.next(
      TurnContext(
        save: save,
        pending: pending,
        staged: staged
      )
    )
    // The save may have changed while the
    // narrator answered (a discard, or
    // another turn): its answer is stale.
    guard campaign.save == save else {
      throw TurnError.stale
    }
    switch step {
    case .roll(let request):
      return try rolling(
        request, pending, staged: staged
      )
    case let .stage(action, effects):
      return try staging(
        action,
        effects,
        pending,
        staged: staged
      )
    case .finish(let ending):
      var drafted = pending
      drafted.draft = ending
      return drafted
    }
  }
