/// The scripted sample's game: straws with
/// the stranger, for a coin each.
extension Sample {
  static var shortStraw: String {
    String(localized: "Short straw")
  }

  static var straws: Option {
    let who = String(
      localized: "The stranger"
    )
    var table = Table(
      game: shortStraw,
      others: [who]
    )
    let coin = Gear.gold.rawValue
    table.stakes = [
      Stake(what: coin, count: 1),
      Stake(who: who, what: coin, count: 1),
    ]
    table.isChance = true
    table.isAgreed = true
    return Option(
      id: "straws",
      label: String(
        localized: "Play short straw"
      ),
      words: ["straw", "game", "play"],
      pass: Outcome(
        text: String(localized: """
          Yours is the longer straw. The \
          stranger laughs, slides a coin \
          across to you, and is gone.
          """),
        next: 2
      ),
      check: Check(
        target: 0,
        fail: Outcome(
          text: String(localized: """
            Yours is the shorter straw. The \
            stranger pockets your coin, \
            tips their hat, and is gone.
            """),
          next: 2
        )
      ),
      game: table
    )
  }

  /// Sets the game, then plays it, if the
  /// character has the coin.
  static func bidding(
    _ table: Table,
    _ name: String,
    _ context: TurnContext
  ) -> Step {
    let coin = context.staged.holding(
      Gear.gold.rawValue, of: nil
    )
    guard coin != nil else {
      return .finish(
        unable(context.save.scene)
      )
    }
    let isSet = context.staged.games.table
      != nil
    return .game(
      Bid(
        action: name,
        move: isSet
          ? .settle(nil) : .set(table)
      )
    )
  }
}
