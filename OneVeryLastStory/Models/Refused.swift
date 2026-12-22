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
  /// A call the tools don't take.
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
