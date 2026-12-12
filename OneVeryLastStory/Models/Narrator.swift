/// What the narrator sees when asked for
/// its next step: the saved state, the turn
/// so far, and the character with the turn's
/// changes staged.
struct TurnContext: Sendable {
  let save: Save
  let pending: Pending
  let staged: Save

  /// What the player did.
  var message: String { pending.message }
}

/// A roll the narrator asks for. `cost` is
/// what the action takes whatever the roll
/// (an arrow once it's fired): staged before
/// rolling, and fixed once it's rolled.
struct Request: Equatable, Sendable {
  let action: String
  let label: String
  let target: Int
  var cost: [Effect] = []
}

/// How a turn ends: the narration, the next
/// suggestions, and where the sample is.
struct Ending: Codable, Equatable,
  Sendable {
  let text: [String]
  let suggestions: [String]
  let scene: Int
}

/// One step of a turn. The engine takes each
/// in turn, saving as it goes, and asks the
/// narrator again until it finishes.
enum Step: Equatable, Sendable {
  case roll(Request)
  case stage(
    action: String,
    effects: [Effect]
  )
  case finish(Ending)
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
  func reconcile(
    _ context: TurnContext,
    _ mismatch: Mismatch
  ) async throws -> Correction
}

extension Narrator {
  /// Keeps the turn as written: the
  /// reviewer's reading stands against it.
  func reconcile(
    _ context: TurnContext,
    _: Mismatch
  ) -> Correction {
    .keeping(context)
  }
}

/// The scripted sample (`Sample`), standing
/// in for the AI.
struct SampleNarrator: Narrator {
  func next(_ context: TurnContext) -> Step {
    Sample.step(context)
  }
}
