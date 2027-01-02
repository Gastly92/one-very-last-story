import Foundation

/// A call to one of the app's tools
/// (`Tools`), as a model sends it
/// mid-answer: the tool's name and JSON
/// arguments.
struct ToolCall: Equatable, Sendable {
  let name: String
  let arguments: Data
}

/// What a narrator model sends as it
/// answers: words of the story, or a call
/// to one of the app's tools.
enum ModelEvent: Equatable, Sendable {
  case text(String)
  case call(ToolCall)
}

/// Why a tool call was refused.
enum ToolError: Error, Equatable {
  /// No tool has this name.
  case unknown(String)
  /// The arguments don't fit the tool (its
  /// name), or a change of this kind.
  case invalid(String)
}

/// The tools a narrator model calls, each
/// ending its step of the turn:
/// - `roll`: a d20 for each who tries an
///   action, `{action, target, tries,
///   play?, cost?, shot?}`, each try
///   `{label, who?, strength?}` (see
///   `Request`), and `shot` what flies,
///   `{item, target?, past?, sturdy?}`
///   (`Landing`).
///   The cost is what the action takes
///   whatever the rolls, staged before
///   rolling.
/// - `search`: a d20 for going through what
///   someone has on them, `{action, of,
///   label, who?, strength?, target?,
///   amount?, play?}` (see `Frisk`).
///   With `spot` in place of `of`, a spot of
///   the place at hand.
/// - `travel`: takes the character somewhere
///   else, `{action, to, pace?}` (see
///   `Trip`).
/// - `game`: sets a game, plays it out or
///   calls it off, `{action, what, game?,
///   with?, stakes?, chance?, answer?,
///   agreed?, winner?}` (see `Bid`).
/// - `change`: an action's changes to the
///   character, `{action, effects}`.
/// - `finish`: ends the turn, `{suggestions,
///   scene?, summary?, met?, blows?,
///   play?}` (the scripted
///   sample's scene; others keep the
///   current one). The summary and who the
///   turn met are the story's memory
///   (`Entry.gist`, `Save.journal`). The
///   blows are the harm the turn ends on,
///   one each at most, `{who?, what, die,
///   deadly?, mortal?}` (no `who`: the
///   character's),
///   and `play` the view of the play, if
///   nothing rolled.
///
/// A change is `{kind, amount?, item?,
/// place?, who?}`: `heal` by `amount`
/// (through the layers, or the one `layer`
/// named; `hurt` is refused, as harm is
/// rolled), `afflict` starts a lasting harm,
/// a `condition`, and `relieve` ends it,
/// `shield` adds a
/// `layer` of `amount` (or makes it
/// larger) and `shed` loses one, `add`
/// or `use` `amount` of
/// `item` (coins too: gold is the item
/// `gold`), or `move` `item` to the
/// `place` the story puts it (back in the
/// pack with none). With `who`, an `add`,
/// `use` or `move` is of that person's
/// things, and a `heal`, `shield` or
/// `shed` of their layers; `join` and
/// `leave` bring `who` into the party or
/// out of it, and `enter` brings in
/// someone else, with `amount` how many
/// and `note` who they are (`Newcomer`).
/// `revive` brings `who` back from death
/// (`Way`). `spot` notes a spot (`who`) of
/// the place at hand, with what's true of it
/// now as `note`.
/// `spend`, `restore` and `grow` take a
/// `pool` and an `amount`; `learn`,
/// `forget` and `rate` take a `skill` (see
/// `Power`),
/// with `who` that companion's. `restore`
/// also meets a need, by 1 to 20, and
/// `need` adds or changes one (`Want`);
/// `grow` can say how the pool comes back,
/// `refill`. `describe`
/// sets an `item`'s `note`, `weight` (of
/// one) and `holds` (how much more the
/// character can carry with it), and
/// `limit` sets what they can carry by
/// themselves, as `weight`. `quest` is what
/// they do about one (`ToolDeed`).
/// Only the engine rolls and writes the
/// save; the ledger checks every
/// change (see `Save.applying`).
enum Tools {
  /// The tools' names.
  enum Name: String {
    case roll, search, travel, change
    case game, finish
  }

  /// The step `call` asks for. A finish
  /// with no scene keeps `scene`.
  static func step(
    for call: ToolCall,
    scene: Int
  ) throws -> Step {
    guard let name = Name(
      rawValue: call.name
    ) else {
      throw ToolError.unknown(call.name)
    }
    do {
      return try step(
        name, call.arguments, scene: scene
      )
    } catch is DecodingError {
      throw ToolError.invalid(call.name)
    }
  }

  private static func step(
    _ name: Name,
    _ json: Data,
    scene: Int
  ) throws -> Step {
    let decoder = JSONDecoder()
    switch name {
    case .roll:
      let roll = try decoder.decode(
        RollCall.self, from: json
      )
      return .roll(try roll.request())
    case .search:
      let search = try decoder.decode(
        SearchCall.self, from: json
      )
      return .search(try search.frisk())
    case .travel:
      let trip = try decoder.decode(
        GoCall.self, from: json
      )
      return .travel(try trip.trip())
    case .game:
      let game = try decoder.decode(
        GameCall.self, from: json
      )
      return .game(try game.bid())
    case .change:
      let change = try decoder.decode(
        ChangeCall.self, from: json
      )
      return try change.step()
    case .finish:
      let finish = try decoder.decode(
        FinishCall.self, from: json
      )
      let landed = try finish.landed()
      return .finish(
        Ending(
          text: [],
          suggestions: finish.suggestions,
          scene: finish.scene ?? scene,
          gist: finish.summary,
          met: finish.met?.map(\.figure),
          blow: landed.own,
          strikes: landed.others,
          fallen: finish.fallen
        )
      )
    }
  }
}

/// A change as the tools write it (see
/// `Tools`), and as the reviewer reports it
/// (`ChatGPTReviewer`).
struct ToolEffect: Codable {
  let kind: String
  var amount: Int?
  var item: String?
  var place: String?
  var who: String?
  /// On `add`: who gave it (`Payment`).
  var from: String?
  var pool: String?
  var skill: ToolTrait?
  var note: String?
  var weight: Double?
  var holds: Double?
  var layer: String?
  var condition: ToolCondition?
  var need: Want?
  var refill: Refill?
  var quest: ToolDeed?
  /// On `describe`: which of `weight` and
  /// `holds` are meant as zero (`Zero`).
  var zero: String?

  /// The companion named, trimmed and cut
  /// to `Companion.nameLength`; `nil` if
  /// none is, or the name is blank.
  private var companion: String? {
    let name = (who ?? "")
      .trimmingCharacters(
        in: .whitespacesAndNewlines
      )
      .prefix(Companion.nameLength)
    return name.isEmpty
      ? nil : String(name)
  }

  init(_ effect: Effect) {
    switch effect {
    case let .add(item, count):
      self = Self("add", count, of: item)
    case let .use(item, count):
      self = Self("use", count, of: item)
    case .hurt(let amount):
      self = Self("hurt", by: amount)
    case .heal(let amount):
      self = Self("heal", by: amount)
    case let .move(item, place):
      kind = "move"
      self.item = item
      self.place = place
    case .join(let who):
      self = Self("join", who)
    case .leave(let who):
      self = Self("leave", who)
    case let .ally(who, trade):
      self = Self(trade.own).of(who)
    case let .teach(who, power):
      self = Self(.power(power)).of(who)
    case .power(let power):
      self = Self(changing: power)
    case let .detail(item, detail):
      self = Self(item, detail)
    case .limit(let most):
      self = Self(limit: most)
    case .layer(let cover):
      self = Self(covering: cover)
    case .afflict(let condition):
      self = Self(starting: condition)
    case .relieve(let name):
      self = Self(ending: name)
    case .need(let want):
      self = Self(needing: want)
    case .enter(let newcomer):
      self = Self(entering: newcomer)
    case .sheet(let made):
      self = Self(making: made)
    case .search(let found):
      self = Self("search", found.who)
    case .place(let setting):
      self = Self(noting: setting)
    case .soul(let soul):
      self = Self(raising: soul)
    case .quest(let deed):
      self = Self(doing: deed)
    case .game(let play):
      self = Self("game", play.receipt)
    }
  }

  /// The change to what's `who`'s.
  private func of(_ who: String) -> Self {
    var theirs = self
    theirs.who = who
    return theirs
  }

  /// The change, or `ToolError.invalid`
  /// naming its kind if there's no such
  /// change (or `item`, `amount` or `who`
  /// is missing or blank, or `item` extra,
  /// or `who` is on a change to health or
  /// a pool).
  /// A change with no `who`, or a blank
  /// one, is the character's own
  /// (`plain`).
  func effect() throws -> Effect {
    try plain.read()
  }

  private func read() throws -> Effect {
    if let power = try power() {
      guard let name = companion else {
        return .power(power)
      }
      // Pools are only the character's:
      // none for `who`.
      guard power.draw == nil else {
        throw ToolError.invalid(kind)
      }
      return .teach(name, power)
    }
    // A blank `who` is gone (`plain`).
    guard let name = companion else {
      return try own()
    }
    switch kind {
    case "join":
      return .join(name)
    case "leave":
      return .leave(name)
    case "enter":
      return entering(name)
    case "spot":
      return .place(
        .spotted(
          Nook(name: name, note: note ?? "")
        )
      )
    case "revive":
      return .soul(.back(name))
    default:
      guard let trade = Trade(try own())
      else {
        throw ToolError.invalid(kind)
      }
      return .ally(name, trade)
    }
  }

  /// The change to the character.
  private func own() throws -> Effect {
    switch (kind, item?.spoken, amount) {
    case let ("add", item?, count?):
      .add(item: item, count: count)
    case let ("use", item?, count?):
      .use(item: item, count: count)
    case let ("heal", nil, amount?):
      mending(amount)
    case let ("shield", nil, amount?):
      .layer(
        .gain(
          layer: try layered(),
          amount: amount
        )
      )
    case ("shed", nil, nil):
      .layer(.lose(layer: try layered()))
    case let ("move", item?, _):
      .move(item: item, place: place)
    case let ("describe", item?, nil):
      try described(item)
    case ("afflict", nil, nil):
      try afflicted()
    case ("relieve", nil, nil):
      try relieved()
    case ("need", nil, nil):
      try needed()
    case ("quest", nil, nil):
      .quest(try pursued())
    case ("limit", nil, nil):
      try capped()
    default:
      throw ToolError.invalid(kind)
    }
  }
}

/// `change`'s arguments.
struct ChangeCall: Codable {
  let action: String
  let effects: [ToolEffect]

  /// The step, with who gave what.
  func step() throws -> Step {
    .stage(
      action: action,
      effects: try effects.map {
        try $0.effect()
      },
      paid: effects.compactMap(\.payment)
    )
  }
}
