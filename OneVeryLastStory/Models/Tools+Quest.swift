/// What the character does about a quest, as
/// the narrator gives it.
struct ToolDeed: Codable {
  let name: String
  let what: String
  var note: String?
}

extension ToolEffect {
  init(doing deed: Deed) {
    kind = "quest"
    switch deed {
    case .take(let name):
      quest = ToolDeed(
        name: name, what: "take"
      )
    case let .learn(name, note):
      quest = ToolDeed(
        name: name, what: "learn", note: note
      )
    case .finish(let name):
      quest = ToolDeed(
        name: name, what: "finish"
      )
    case .drop(let name):
      quest = ToolDeed(
        name: name, what: "drop"
      )
    }
  }

  /// The deed, or `ToolError.invalid` if it
  /// isn't one.
  func pursued() throws -> Deed {
    guard let quest else {
      throw ToolError.invalid(kind)
    }
    switch (quest.what, quest.note) {
    case ("take", _):
      return .take(quest.name)
    case let ("learn", note?):
      return .learn(quest.name, note)
    case ("finish", _):
      return .finish(quest.name)
    case ("drop", _):
      return .drop(quest.name)
    default:
      throw ToolError.invalid(kind)
    }
  }
}

/// A quest as the Keeper gives it (`plot`),
/// held to the app's bounds.
struct ToolQuest: Decodable {
  private enum CodingKeys: String,
    CodingKey {
    case name, giver, hook, truth, place
    case tells
    case minutes, lasts, sign, scene, ending
    case haunt = "heard_at"
    case wait = "starts_in"
  }

  let name: String
  let truth: String
  var giver: String?
  var hook: String?
  var haunt: String?
  /// What the hook tells of it: "place",
  /// "time".
  var tells: [String]?
  var place: String?
  var minutes: Int?
  var wait: Int?
  var lasts: Int?
  var sign: String?
  var scene: String?
  var ending: String?

  /// The quest in the story `save`, or `nil`
  /// with no name or nothing behind it. A
  /// model fills in 0 for what has no time.
  func quest(in save: Save) -> Quest? {
    guard let title = name.filled(
      Quest.nameLength
    ),
      let real = said(truth)
    else { return nil }
    var made = Quest(
      name: title, truth: real
    )
    made.giver = giver?.filled(
      Companion.nameLength
    )
    made.hook = said(hook) ?? ""
    made.haunt = haunt?.filled(
      Companion.nameLength
    )
    made.sign = said(sign) ?? ""
    made.scene = said(scene) ?? ""
    made.ending = said(ending) ?? ""
    made.site = place?.filled(
      Companion.nameLength
    )
    .map {
      Quest.Site(
        place: $0,
        isKnown: knows("place"),
        minutes: minutes?.held(
          to: 0...Exit.longest
        ),
        origin: save.world.whereabouts
      )
    }
    made.span = span(
      from: save.upkeep.clock
    )
    return made
  }

  private func span(
    from clock: Int
  ) -> Quest.Span? {
    guard let lasts, lasts > 0 else {
      return nil
    }
    let start = clock + (wait ?? 0)
      .held(to: Upkeep.spans)
    return Quest.Span(
      from: start,
      until: start
        + lasts.held(to: Upkeep.spans),
      isKnown: knows("time")
    )
  }

  private func knows(
    _ what: String
  ) -> Bool {
    tells?.contains(what) == true
  }

  private func said(
    _ text: String?
  ) -> String? {
    text?.filled(Quest.length)
  }
}

extension Save {
  /// `quest` as the story can take it now:
  /// `nil` if the character could never come
  /// across it, its time is up, there's one
  /// of its name, or it gives away something
  /// hidden.
  func fitted(_ quest: Quest) -> Quest? {
    let isFound = quest.site != nil
      && quest.span != nil
      && !quest.scene.isEmpty
    let isTimely = quest.span.map {
      $0.until > upkeep.clock
        && !quest.ending.isEmpty
    } ?? true
    let told = [
      quest.name, quest.hook, quest.sign,
      quest.scene, quest.ending,
      quest.giver ?? "",
      quest.site?.place ?? "",
    ]
    .joined(separator: "\n")
    guard isFound || !quest.hook.isEmpty,
      isTimely,
      plot.slot(of: quest.name) == nil,
      !hides(told)
    else { return nil }
    var fit = quest
    // What its hook names isn't a secret.
    if let site = quest.site,
      (quest.name + "\n" + quest.hook)
        .names(site.place) {
      fit.site?.isKnown = true
    }
    return fit
  }
}

extension Plot {
  /// For someone who wasn't there: what was
  /// taken is open again, and still to be
  /// heard of.
  mutating func forget() {
    for slot in quests.indices
    where quests[slot].isLive {
      quests[slot].stage = .open
      quests[slot].notes = []
      quests[slot].taken = nil
      quests[slot].isHeard = false
      quests[slot].isMet = false
    }
  }
}

extension Trip {
  /// Going to `name`, `foot` minutes' walk
  /// away.
  func step(
    to name: String,
    _ foot: Int
  ) -> Setting {
    .went(
      name,
      minutes: minutes(for: foot),
      foot: pace > 1 ? foot : nil
    )
  }
}

extension Setting {
  /// How far the Keeper put a place it made.
  var away: Int? {
    guard case .laid(let place, _, _) = self
    else { return nil }
    return place.away
  }
}

extension Save {
  /// The story with the character in `world`
  /// as it is now.
  func at(_ world: World) -> Self {
    var moved = self
    moved.world = world
    return moved
  }
}
