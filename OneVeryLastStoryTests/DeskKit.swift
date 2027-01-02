import Foundation
@testable import OneVeryLastStory

/// What the desk's tests share: a desk that
/// keeps what's typed in a suite of its own,
/// new for each test.
struct DeskKit {
  let turn = TurnKit()
  private let suite = UUID().uuidString

  /// The step that ends the turn.
  var ending: Step { .finish(turn.done) }

  private var defaults: UserDefaults {
    UserDefaults(suiteName: suite)
      ?? .standard
  }

  @MainActor
  func desk(
    _ presence: Presence? = nil,
    hold: Lease? = nil,
    online: Online? = nil,
    patience: Patience = Patience(
      tick: .milliseconds(20), ticks: 9999
    ),
    pose: Desk.Pose = Desk.Pose()
  ) -> Desk {
    Desk(
      Desk.Ways(
        presence: presence ?? Presence(),
        hold: hold,
        online: online,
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
}

/// Loses the connection so many times, then
/// answers.
actor DropNarrator: Narrator {
  private var drops: Int
  private let error: any Error
  private let step: Step

  init(
    _ drops: Int,
    then step: Step,
    by error: any Error = URLError(
      .networkConnectionLost
    )
  ) {
    self.drops = drops
    self.error = error
    self.step = step
  }

  func next(
    _: TurnContext
  ) throws -> Step {
    guard drops == 0 else {
      drops -= 1
      throw error
    }
    return step
  }
}
