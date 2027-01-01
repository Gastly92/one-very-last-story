/// `finish`'s arguments.
struct FinishCall: Codable {
  let suggestions: [String]
  var scene: Int?
  var summary: String?
  var met: [ToolFigure]?
  var blows: [ToolBlow]?
  var play: Int?
  /// The name of the character, if they
  /// died.
  var fallen: String?
}

extension FinishCall {
  /// The harm it ends on: the character's,
  /// and one each at most for others.
  func landed() throws -> (
    own: Blow?, others: [Blow]?
  ) {
    let all = try (blows ?? []).compactMap {
      try $0.blow(play)
    }
    let others = all.filter {
      $0.who != nil
    }
    .prefix(Companion.most)
    return (
      own: all.first { $0.who == nil },
      others: others.isEmpty
        ? nil : Array(others)
    )
  }
}

extension ToolEffect {
  init(needing want: Want) {
    kind = "need"
    need = want
  }

  init(limit most: Double) {
    kind = "limit"
    weight = most
  }

  /// A spot, or the app's own word on where
  /// they are, which no tool takes.
  init(noting setting: Setting) {
    guard case .spotted(let nook) = setting
    else {
      self.init("place", setting.receipt)
      return
    }
    self.init("spot", nook.name)
    note = nook.note
  }

  /// The app's own: no tool takes it.
  init(making made: Companion) {
    kind = "sheet"
    who = made.name
  }

  /// A change that only names someone.
  init(_ kind: String, _ who: String) {
    self.kind = kind
    self.who = who
  }

  init(covering cover: Cover) {
    kind = cover.kind
    amount = cover.amount
    layer = cover.name
  }

  /// Things gained or spent.
  init(
    _ kind: String,
    _ count: Int,
    of item: String
  ) {
    self.kind = kind
    amount = count
    self.item = item
  }

  /// Harm or mending.
  init(_ kind: String, by amount: Int) {
    self.kind = kind
    self.amount = amount
  }

  /// Bringing someone back, or the app's own
  /// word that it's too late.
  init(raising soul: Soul) {
    switch soul {
    case .back(let name):
      self.init("revive", name)
    case .lost(let name):
      self.init("lost", name)
    }
  }

  init(entering newcomer: Newcomer) {
    kind = "enter"
    who = newcomer.name
    amount = newcomer.count
    note = newcomer.note
  }

  /// `name` coming in: one of them, if it
  /// doesn't say how many.
  func entering(_ name: String) -> Effect {
    .enter(
      Newcomer(
        name: name,
        count: max(amount ?? 1, 1),
        note: note ?? ""
      )
    )
  }
}

/// Someone's sheet as the Keeper gives it
/// (`make`).
struct ToolSheet: Decodable {
  let name: String
  let layers: [Opening.Reserve]
  var skills: [ToolTrait]?
  var items: [ToolThing]?

  /// The sheet, held to the app's bounds:
  /// what doesn't fit is left out.
  var sheet: Companion {
    var made = Companion(
      name: name.cut(
        to: Companion.nameLength
      ),
      items: []
    )
    // Outermost first, and each new one
    // goes on the outside.
    for layer in layers.reversed()
    where made.layers.slot(
      of: layer.name
    ) == nil {
      try? made.layers.apply(
        .gain(
          layer: layer.name,
          amount: layer.size
        )
      )
    }
    for skill in skills ?? [] {
      try? made.apply(.learn(skill.trait))
    }
    var names: Set<String> = []
    let kept = (items ?? []).filter {
      $0.stack.isCounted
        && !$0.stack.item.folded.isEmpty
        && names.insert(
          $0.stack.item.folded
        ).inserted
    }
    made.items = kept
      .filter { $0.secret == nil }
      .map(\.stack)
    made.secrets = kept
      .compactMap(\.secret)
    return made
  }
}

/// How someone meets a blow, as the
/// Guardian and the Keeper give it for
/// anyone but the character.
struct ToolWard: Decodable {
  let who: String
  var layer: String?
  var answer: String?
  var die: Int?

  /// The defense, or `nil` if it doesn't
  /// say one.
  var ward: Ward? {
    guard let layer,
      let how = Defense.Answer(answer, die)
    else { return nil }
    return Ward(
      who: who,
      defense: Defense(
        layer: layer, answer: how
      )
    )
  }
}

extension Defense.Answer {
  /// As the tools write it, with its `die`.
  init?(_ name: String?, _ die: Int?) {
    switch name {
    case "die":
      guard let size = Dice.size(die) else {
        return nil
      }
      self = .die(size)
    case "through":
      self = .through
    case "immune":
      self = .immune
    default:
      return nil
    }
  }
}
