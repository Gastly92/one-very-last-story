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
///   play?, cost?}`, each try `{label,
///   who?, strength?}` (see `Request`).
///   The cost is what the action takes
///   whatever the rolls, staged before
///   rolling.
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
///   deadly?}` (no `who`: the character's),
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
/// (`Way`).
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
/// themselves, as `weight`.
/// Only the engine rolls and writes the
/// save; the ledger checks every
/// change (see `Save.applying`).
enum Tools {
  /// The tools' names.
  enum Name: String {
    case roll, change, finish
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
    case .change:
      let change = try decoder.decode(
        ChangeCall.self, from: json
      )
      return .stage(
        action: change.action,
        effects: try change.effects.map {
          try $0.effect()
        }
      )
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
    case let .stage(action, effects):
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

/// A change as the tools write it (see
/// `Tools`), and as the reviewer reports it
/// (`ChatGPTReviewer`).
struct ToolEffect: Codable {
  let kind: String
  var amount: Int?
  var item: String?
  var place: String?
  var who: String?
  var pool: String?
  var skill: ToolTrait?
  var note: String?
  var weight: Double?
  var holds: Double?
  var layer: String?
  var condition: ToolCondition?
  var need: Want?
  var refill: Refill?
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
      kind = "add"
      amount = count
      self.item = item
    case let .use(item, count):
      kind = "use"
      amount = count
      self.item = item
    case .hurt(let amount):
      kind = "hurt"
      self.amount = amount
    case .heal(let amount):
      kind = "heal"
      self.amount = amount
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
      kind = cover.kind
      amount = cover.amount
      layer = cover.name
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
    case .soul(let soul):
      self = Self(raising: soul)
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
    switch (kind, item, amount) {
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
    case ("limit", nil, nil):
      try capped()
    default:
      throw ToolError.invalid(kind)
    }
  }
}

/// `change`'s arguments.
private struct ChangeCall: Codable {
  let action: String
  let effects: [ToolEffect]
}
