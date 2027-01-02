import Foundation

/// A step as the call that asks for it.
extension Tools {
  /// The call that asks for `step`, as a
  /// model would make it. A finish's text
  /// isn't part of it: a model writes that
  /// as it goes.
  static func call(
    for step: Step
  ) -> ToolCall {
    switch step {
    case .roll(let request):
      call(.roll, RollCall(request))
    case .search(let frisk):
      call(.search, SearchCall(frisk))
    case .travel(let trip):
      call(.travel, GoCall(trip))
    case .game(let bid):
      call(.game, GameCall(bid))
    case let .stage(action, effects, _):
      call(
        .change,
        ChangeCall(
          action: action,
          effects: effects.map(
            ToolEffect.init
          )
        )
      )
    case .finish(let ending):
      call(
        .finish,
        FinishCall(
          suggestions: ending.suggestions,
          scene: ending.scene,
          summary: ending.gist,
          met: ending.met?.map(
            ToolFigure.init
          ),
          blows: ending.blows.map(
            ToolBlow.init
          ),
          play: ending.blows.first?.play,
          fallen: ending.fallen
        )
      )
    }
  }

  private static func call(
    _ name: Name,
    _ arguments: some Encodable
  ) -> ToolCall {
    let json = try? JSONEncoder()
      .encode(arguments)
    return ToolCall(
      name: name.rawValue,
      arguments: json ?? Data()
    )
  }
}
