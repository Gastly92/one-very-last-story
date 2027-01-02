/// What the narrator sees when asked for
/// its next step: the saved state, the turn
/// so far, and the character with the turn's
/// changes staged. It writes the story as
/// it goes to `telling`, which the screen
/// shows and the engine saves with the step.
/// `last`: the app refused as many of its
/// steps as the turn has patience for, so
/// this answer can only end the turn.
struct TurnContext: Sendable {
  let save: Save
  let pending: Pending
  let staged: Save
  let telling: Telling
  var last = false

  /// What the player did.
  var message: String { pending.message }
}

/// How a turn ends: the narration, the next
/// suggestions, and where the sample is. A
/// narrator that writes as it goes adds
/// only what it didn't write (see
/// `TurnContext.telling`).
struct Ending: Codable, Equatable,
  Sendable {
  let text: [String]
  let suggestions: [String]
  let scene: Int
  /// The turn in a sentence or two, for
  /// the story's memory (`Entry.gist`).
  var gist: String?
  /// Who and what the turn introduced or
  /// changed, for the journal.
  var met: [Figure]?
  /// The harm the turn ends on, if any
  /// (since 0.9.0).
  var blow: Blow?
  /// The harm it ends on for anyone else,
  /// one each at most (since 0.11.0).
  var strikes: [Blow]?
  /// The character's name, if the turn tells
  /// their death (since 0.12.0).
  var fallen: String?

  /// All of it, the character's first.
  var blows: [Blow] {
    [blow].compactMap(\.self)
      + (strikes ?? [])
  }
}

/// One step of a turn. The engine takes each
/// in turn, saving as it goes, and asks the
/// narrator again until it finishes.
enum Step: Equatable, Sendable {
  case roll(Request)
  case search(Frisk)
  case travel(Trip)
  case game(Bid)
  case stage(
    action: String,
    effects: [Effect],
    paid: [Payment] = []
  )
  case finish(Ending)

  /// Whether it ends the turn.
  var isFinish: Bool {
    if case .finish = self {
      return true
    }
    return false
  }
}

/// Tells the story. It can ask for rolls and
/// propose changes, but only the engine
/// rolls and writes the save.
protocol Narrator: Sendable {
  func next(
    _ context: TurnContext
  ) async throws -> Step

  /// Corrects a finished turn the reviewer
  /// read differently: its changes (rolls
  /// and their costs stay) and its text.
  /// `reviewed` is what the reviewer says
  /// changed, and `evidence` the words it
  /// read that in.
  func reconcile(
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String
  ) async throws -> Correction
}

extension Narrator {
  /// Keeps the turn as written: the
  /// reviewer's reading stands against it.
  func reconcile(
    _ context: TurnContext,
    reviewed _: [Effect],
    evidence _: String
  ) -> Correction {
    .keeping(context)
  }
}
