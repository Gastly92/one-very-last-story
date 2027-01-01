/// Something going on in the world that the
/// character may take up (since 0.16.0). The
/// Keeper makes it, whole; the narrator
/// hears each part only when the character
/// could, and taking it is the player's.
struct Quest: Codable, Equatable,
  Identifiable, Sendable {
  enum Stage: String, Codable, Sendable {
    /// Not taken, heard of or not.
    case open
    case active, done, dropped
    /// It ended without them, at its time.
    case over
  }

  /// Where it happens.
  struct Site: Codable, Equatable, Sendable {
    let place: String
    /// Whether whoever hears of it is told
    /// where.
    var isKnown = false
    /// How far it is on foot, in minutes,
    /// from the place called `origin` (its
    /// key).
    var minutes: Int?
    var origin: String?
  }

  /// When it happens, by the story's clock.
  struct Span: Codable, Equatable, Sendable {
    var from: Int
    var until: Int
    var isKnown = false
  }

  /// The longest name and words kept, and
  /// the most lines of what's known.
  static let nameLength = 60
  static let length = 300
  static let lines = 12

  let name: String
  /// Who asks for it, if anyone does.
  var giver: String?
  /// How the character could hear of it, and
  /// the one place where, if it's only
  /// there.
  var hook = ""
  var haunt: String?
  /// What's really going on: the Keeper's.
  let truth: String
  var site: Site?
  var span: Span?
  /// What shows there beforehand, and what
  /// happens then.
  var sign = ""
  var scene = ""
  /// What comes of it if nobody does
  /// anything.
  var ending = ""
  var stage = Stage.open
  /// What the character knows of it, oldest
  /// first.
  var notes: [String] = []
  /// The clock when it was taken.
  var taken: Int?
  /// Whether the narrator was given its
  /// hook, and its scene.
  var isHeard = false
  var isMet = false
  /// Whether what came of it is still to be
  /// told.
  var isNews = false

  var id: String { name }
  var key: String { name.folded }

  /// Whether it's still going on, taken or
  /// not.
  var isLive: Bool {
    stage != .done && stage != .over
  }
}

/// The quests of a story.
struct Plot: Codable, Equatable, Sendable {
  /// The most taken at once, not taken, and
  /// behind the character.
  static let active = 3
  static let open = 4
  static let past = 30
  /// The turns between two times the Keeper
  /// is asked for more, at least: when
  /// there's little going on, and when
  /// there's enough.
  static let rest = 5
  static let long = 15
  /// How many wait to be found before that's
  /// enough.
  static let enough = 2

  /// Oldest first.
  var quests: [Quest] = []
  /// The save's revision when the Keeper was
  /// last asked.
  var last: Int?

  func slot(of name: String) -> Int? {
    let key = name.folded
    return quests.firstIndex {
      $0.key == key
    }
  }

  func at(_ stage: Quest.Stage) -> [Quest] {
    quests.filter { $0.stage == stage }
  }

  /// Whether the Keeper is asked for more
  /// once the save is at `revision`.
  func isDue(at revision: Int) -> Bool {
    guard let last else {
      return true
    }
    let isBusy = !at(.active).isEmpty
      || at(.open).count >= Self.enough
    let pause = isBusy
      ? Self.long : Self.rest
    return revision - last >= pause
  }

  /// Whether whoever hears of a quest is
  /// told of the place `name`.
  func tells(of name: String) -> Bool {
    quests.compactMap(\.site).contains {
      $0.isKnown
        && $0.place.folded == name.folded
    }
  }

  /// Puts `made` in, and lets go of the
  /// oldest past the most kept: of those not
  /// taken, the unheard first.
  mutating func add(_ made: [Quest]) {
    quests += made.filter {
      slot(of: $0.name) == nil
    }
    let idle = at(.open)
      .filter { !$0.isHeard }
      + at(.open).filter(\.isHeard)
    let old = at(.dropped) + quests
      .filter { !$0.isLive }
    let gone = idle
      .prefix(max(idle.count - Self.open, 0))
      + old
      .prefix(max(old.count - Self.past, 0))
    let keys = gone.map(\.key)
    quests.removeAll {
      keys.contains($0.key)
    }
  }
}

/// What the player's character does about a
/// quest, as the narrator's `quest` change
/// tells it.
enum Deed: Codable, Equatable, Sendable {
  case take(String)
  case learn(String, String)
  case finish(String)
  case drop(String)

  var name: String {
    switch self {
    case .take(let name),
      .learn(let name, _),
      .finish(let name),
      .drop(let name):
      name
    }
  }

  /// What the story shows of it.
  var receipt: String {
    switch self {
    case .take(let name):
      String(
        localized: "Quest taken: \(name)"
      )
    case let .learn(name, note):
      String(localized: "\(name): \(note)")
    case .finish(let name):
      String(
        localized: "Quest done: \(name)"
      )
    case .drop(let name):
      String(
        localized: "Quest let go: \(name)"
      )
    }
  }
}

extension Save {
  /// Does `deed`. Only a quest the character
  /// could know of can be taken, and only a
  /// taken one done or dropped.
  mutating func apply(
    _ deed: Deed
  ) throws {
    guard let slot = plot.slot(
      of: deed.name
    ) else {
      throw LedgerError.missing(deed.name)
    }
    var quest = plot.quests[slot]
    switch deed {
    case .take:
      guard quest.stage == .open
        || quest.stage == .dropped
      else {
        throw LedgerError.missing(quest.name)
      }
      guard plot.at(.active).count
        < Plot.active
      else {
        throw LedgerError.tooMany(quest.name)
      }
      quest.stage = .active
      quest.taken = upkeep.clock
      quest.note(
        quest.hook.isEmpty
          ? quest.scene : quest.hook
      )
    case .learn(_, let note):
      guard quest.isLive else {
        throw LedgerError.missing(quest.name)
      }
      quest.note(note)
    case .finish, .drop:
      guard quest.stage == .active else {
        throw LedgerError.missing(quest.name)
      }
      if case .drop = deed {
        quest.stage = .dropped
      } else {
        quest.stage = .done
      }
    }
    plot.quests[slot] = quest
  }
}

private extension Quest {
  /// Adds `line` to what's known, once.
  mutating func note(_ line: String) {
    let kept = line.cut(to: Self.length)
    guard !kept.isEmpty,
      !notes.contains(kept)
    else { return }
    notes.append(kept)
    notes = Array(notes.suffix(Self.lines))
  }
}
