import Foundation

/// A step of the narrator's the app
/// refused: what the narrator is told of
/// it, so it can put it right within the
/// turn, and the error the turn stops with
/// if it runs out of tries
/// (`TurnRunner.patience`).
struct Refused: Error {
  let note: String
  let cause: any Error
}

extension Refused {
  /// The most of a call's arguments a
  /// note quotes.
  static let quoted = 300

  /// `call`, which the tools don't take,
  /// with what it sent: the narrator
  /// sees what to put right, and so does
  /// whoever reads the Turns screen.
  init(_ error: ToolError, call: ToolCall) {
    cause = error
    let sent = String(
      bytes: call.arguments,
      encoding: .utf8
    ) ?? ""
    let name = call.name
    let args = sent.prefix(Self.quoted)
    switch error {
    case .unknown:
      note = """
        `\(name)`: there's no such tool
        """
    case .invalid(ToolEffect.harm):
      note = """
        `\(name)`: harm isn't a change: end \
        the turn on `blows`, or `afflict` \
        what lasts
        """
    case .invalid(Tools.Name.game.rawValue):
      // They may hold the answer, which no
      // screen shows.
      note = """
        `\(name)`: its arguments don't fit
        """
    case .invalid(name):
      note = """
        `\(name)`: its arguments don't \
        fit: \(args)
        """
    case .invalid(let kind):
      note = """
        `\(name)`: its `\(kind)` doesn't \
        fit: \(args)
        """
    }
  }

  /// An answer of `who`'s that called none
  /// of their tools.
  static func silent(_ who: String) -> Self {
    Self(
      note: "\(who) called no tool",
      cause: ReviewError.noCall
    )
  }

  /// One that called more than one.
  static func crowded(
    _ who: String
  ) -> Self {
    Self(
      note: """
        \(who) called more than one tool
        """,
      cause: ChatGPTError.manyCalls
    )
  }

  /// `step`, asked for in the narrator's
  /// last answer, which can only end the
  /// turn.
  init(beyond step: Step) {
    cause = TurnError.overstepped
    let name = Tools.call(for: step).name
    note = """
      `\(name)`: this answer can only \
      call `finish`
      """
  }

  /// A call a model's adapter refused
  /// before the tools saw it.
  init(_ error: ToolError) {
    cause = error
    switch error {
    case .unknown(let name):
      note = """
        `\(name)`: there's no such tool
        """
    case .invalid(let name):
      note = """
        `\(name)`: its arguments don't fit
        """
    }
  }

  /// `effects`, asked for through `call`,
  /// which the ledger refused.
  init(
    _ error: LedgerError,
    call: String,
    effects: [Effect]
  ) {
    cause = error
    let asked = effects.map(\.receipt)
      .joined(separator: ", ")
    let why = switch error {
    case .notPositive:
      "an amount must be 1 or more"
    case .missing(let name):
      """
      the sheet has no \(name), or not \
      that much
      """
    case .tooMany(let name):
      "the sheet has no room for \(name)"
    case .lastLayer(let name):
      """
      \(name) is the last layer: `shield` \
      another before it goes
      """
    case .stranger(let name):
      """
      no one and no spot here is called \
      \(name): `enter` them first if \
      they're a person or an animal, or \
      `spot` it first if it's part of this \
      place
      """
    case .notSomeone(let name):
      """
      \(name) is a place, not someone: \
      only people and animals `join` or \
      `enter`. To leave a thing there, \
      `use` it and `add` it to \(name)
      """
    }
    note = "\(call) (\(asked)): \(why)"
  }
}

extension Save {
  /// The save with `effects` applied, as
  /// the narrator asked through `call`;
  /// throws `Refused` if the ledger
  /// refuses any.
  func taking(
    _ effects: [Effect],
    for call: String
  ) throws -> Self {
    do {
      return try applying(effects)
    } catch let error as LedgerError {
      throw Refused(
        error, call: call, effects: effects
      )
    }
  }
}
