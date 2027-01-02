import Foundation
@testable import OneVeryLastStory

/// What the desk's tests share: a desk that
/// keeps what's typed in a suite of its own.
struct DeskKit {
  let turn = TurnKit()
  private let suite = "desk.tests"

  /// The step that ends the turn.
  var ending: Step { .finish(turn.done) }

  private var defaults: UserDefaults {
    UserDefaults(suiteName: suite)
      ?? .standard
  }

  @MainActor
  func desk(
    _ presence: Presence? = nil,
    patience: Patience = Patience(),
    pose: Desk.Pose = Desk.Pose(),
    hold: Hold? = nil
  ) -> Desk {
    Desk(
      Desk.Ways(
        presence: presence ?? Presence(),
        hold: hold,
        drafts: Drafts(defaults: defaults),
        patience: patience
      ),
      pose: pose
    )
  }

  @MainActor
  func runner(
    _ narrator: any Narrator
  ) -> TurnRunner {
    turn.runner(narrator)
  }

  func clear() {
    defaults.removePersistentDomain(
      forName: suite
    )
  }
}

/// Loses the connection so many times, then
/// answers.
actor DropNarrator: Narrator {
  private var drops: Int
  private let step: Step

  init(_ drops: Int, then step: Step) {
    self.drops = drops
    self.step = step
  }

  func next(
    _: TurnContext
  ) throws -> Step {
    guard drops == 0 else {
      drops -= 1
      throw URLError(.networkConnectionLost)
    }
    return step
  }
}
