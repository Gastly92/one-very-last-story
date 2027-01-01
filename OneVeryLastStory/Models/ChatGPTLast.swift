import Foundation

/// The narrator's last answer of a turn
/// (`TurnContext.last`): it can only end
/// the turn, so a turn whose steps the
/// app keeps refusing still finishes, and
/// so does one the judge ruled on.
extension ChatGPT {
  /// The tools the narrator may call in
  /// `context`: all of them, or only
  /// `finish` for its last answer.
  static func offered(
    _ context: TurnContext
  ) throws -> [Any] {
    let json = try JSONSerialization
      .jsonObject(with: Data(tools.utf8))
    let all = json as? [[String: Any]]
    let finish = Tools.Name.finish.rawValue
    return (all ?? []).filter {
      !context.last
        || $0["name"] as? String == finish
    }
  }

  /// What the narrator is asked in
  /// `context`: the game as it stands,
  /// and for its last answer, to end the
  /// turn, or tell what the judge ruled.
  static func asked(
    _ context: TurnContext
  ) -> String {
    let game = prompt(context)
    guard context.last else {
      return game
    }
    if let toll = context.pending.toll,
      let fate = toll.fate {
      return """
        \(game)

        \(aftermath(
          toll,
          fate,
          gust: context.pending.jest?.gust
            ?? ""
        ))
        """
    }
    return """
      \(game)

      \(lastAnswer)
      """
  }

  /// What the narrator is told once the
  /// app refused too many of its calls.
  static let lastAnswer = """
    Too many of your calls were refused, \
    so this is your last answer for this \
    turn: no more rolls or changes. Tell \
    how the turn ends, then call `finish`. \
    The turn's check works out what your \
    words changed.
    """
}
