/// A change to the character, as the ledger
/// applies it (see `Save.applying`). Coins
/// are items: gold is `add` or `use` of
/// `gold`. `move` puts an item the
/// character has where the story says
/// (`place`; back in the pack if `nil`);
/// it changes nothing they own. A
/// companion `join`s or `leave`s the
/// party (taking their things), and
/// `ally` changes what one carries.
/// `power` changes the character's pools
/// and skills (`Power`), and `teach` a
/// companion's skills. `detail` notes
/// what's known about an item they have
/// (`Detail`), and `limit` sets how much
/// they can carry. `hurt` and `heal` go
/// through the character's layers
/// (`Save.harm`, `Save.mend`), and `layer`
/// changes one by name (`Cover`).
/// `afflict` starts harm that lasts
/// (`Condition`), and `relieve` ends it.
/// `need` adds or changes something the
/// character must see to (`Need`).
/// `enter` brings in someone who isn't with
/// the character (`Newcomer`), whom `leave`
/// sends off again, and `sheet` puts what
/// the Keeper made on someone's sheet: the
/// app's own, never a model's to ask for.
/// `search` tells what a search of someone
/// found (`Found`), the app's own too.
/// `place` moves the character, and tells
/// what the app knows of places (`Setting`),
/// the app's own too.
/// `soul` brings the player's character
/// back from death, by the way back the
/// save has (`Way`), or lets them go.
/// `quest` is what the character does about
/// a quest the Keeper made (`Deed`).
/// `game` is what's done about a game
/// (`Play`), the app's own too.
enum Effect: Codable, Equatable, Sendable {
  case add(item: String, count: Int)
  case use(item: String, count: Int)
  case hurt(Int)
  case heal(Int)
  case move(item: String, place: String?)
  case join(String)
  case leave(String)
  case ally(String, Trade)
  case power(Power)
  case teach(String, Power)
  case detail(item: String, Detail)
  case limit(Double)
  case layer(Cover)
  case afflict(Condition)
  case relieve(String)
  case need(Want)
  case enter(Newcomer)
  case sheet(Companion)
  case search(Found)
  case place(Setting)
  case soul(Soul)
  case quest(Deed)
  case game(Play)

  init(from decoder: any Decoder) throws {
    self = try Stored(from: decoder).effect
  }

  func encode(
    to encoder: any Encoder
  ) throws {
    try Stored(self).encode(to: encoder)
  }
}

/// An `Effect` as saved, and as saves
/// before 0.5.6 kept gold, which reads as
/// the gold item.
private enum Stored: Codable {
  case gainGold(Int)
  case spendGold(Int)
  case add(item: String, count: Int)
  case use(item: String, count: Int)
  case hurt(Int)
  case heal(Int)
  case move(item: String, place: String?)
  case join(String)
  case leave(String)
  case ally(who: String, trade: Trade)
  case power(Power)
  case teach(who: String, power: Power)
  case detail(item: String, detail: Detail)
  case limit(Double)
  case layer(Cover)
  case afflict(Condition)
  case relieve(String)
  case need(Want)
  case enter(Newcomer)
  case sheet(Companion)
  case search(Found)
  case place(Setting)
  case soul(Soul)
  case quest(Deed)
  case game(Play)

  init(_ effect: Effect) {
    switch effect {
    case let .add(item, count):
      self = .add(item: item, count: count)
    case let .use(item, count):
      self = .use(item: item, count: count)
    case .hurt(let amount):
      self = .hurt(amount)
    case .heal(let amount):
      self = .heal(amount)
    case let .move(item, place):
      self = .move(item: item, place: place)
    case .join(let who):
      self = .join(who)
    case .leave(let who):
      self = .leave(who)
    case let .ally(who, trade):
      self = .ally(who: who, trade: trade)
    case .power(let power):
      self = .power(power)
    case let .teach(who, power):
      self = .teach(who: who, power: power)
    case let .detail(item, detail):
      self = .detail(
        item: item, detail: detail
      )
    case .limit(let most):
      self = .limit(most)
    case .layer(let cover):
      self = .layer(cover)
    case .afflict(let condition):
      self = .afflict(condition)
    case .relieve(let name):
      self = .relieve(name)
    case .need(let want):
      self = .need(want)
    case .enter(let newcomer):
      self = .enter(newcomer)
    case .sheet(let made):
      self = .sheet(made)
    case .search(let found):
      self = .search(found)
    case .place(let setting):
      self = .place(setting)
    case .soul(let soul):
      self = .soul(soul)
    case .quest(let deed):
      self = .quest(deed)
    case .game(let play):
      self = .game(play)
    }
  }

  var effect: Effect {
    let gold = Gear.gold.rawValue
    return switch self {
    case .gainGold(let amount):
      .add(item: gold, count: amount)
    case .spendGold(let amount):
      .use(item: gold, count: amount)
    case let .add(item, count):
      .add(item: item, count: count)
    case let .use(item, count):
      .use(item: item, count: count)
    case .hurt(let amount):
      .hurt(amount)
    case .heal(let amount):
      .heal(amount)
    case let .move(item, place):
      .move(item: item, place: place)
    case .join(let who):
      .join(who)
    case .leave(let who):
      .leave(who)
    case let .ally(who, trade):
      .ally(who, trade)
    case .power(let power):
      .power(power)
    case let .teach(who, power):
      .teach(who, power)
    case let .detail(item, detail):
      .detail(item: item, detail)
    case .limit(let most):
      .limit(most)
    case .layer(let cover):
      .layer(cover)
    case .afflict(let condition):
      .afflict(condition)
    case .relieve(let name):
      .relieve(name)
    case .need(let want):
      .need(want)
    case .enter(let newcomer):
      .enter(newcomer)
    case .sheet(let made):
      .sheet(made)
    case .search(let found):
      .search(found)
    case .place(let setting):
      .place(setting)
    case .soul(let soul):
      .soul(soul)
    case .quest(let deed):
      .quest(deed)
    case .game(let play):
      .game(play)
    }
  }
}
